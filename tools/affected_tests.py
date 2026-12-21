#!/usr/bin/env python3
"""Static dependency graph for selecting Godot test cases affected by a change."""

from __future__ import annotations

import argparse
from collections import Counter, deque
import fnmatch
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

RES_PREFIX = "res://"
CASES_REL = "src/tests/cases"
LEVEL_LIST_REL = "src/core/run/levels.tres"
HARNESS_FILES = {
	"src/project.godot",
	"src/tests/test_runner.gd",
	"src/tests/test_runner.tscn",
	"src/tests/test_session.gd",
	"src/tests/trials_test.gd",
}
GLOBAL_DIRS = ("tools/",)
SRC_CODE_EXTS = {".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".uid", ".import"}

RE_CLASS_NAME = re.compile(r"^\s*class_name\s+([A-Za-z_][A-Za-z0-9_]*)", re.M)
RE_EXTENDS_CLASS = re.compile(r"^\s*extends\s+([A-Za-z_][A-Za-z0-9_]*)", re.M)
RE_STRING_RES = re.compile(r"""["'](res://[^"'\n]+)["']""")
RE_STRING_UID = re.compile(r"""["'](uid://[A-Za-z0-9_]+)["']""")
RE_EXT_RESOURCE = re.compile(r"\[ext_resource\b([^\]]+)\]")
RE_ATTR = re.compile(r'(\w+)="([^"]*)"')
RE_HEADER_UID = re.compile(r'^\[gd_(?:scene|resource)\b[^\]]*\buid="(uid://[^"]+)"')
RE_HEADER_SCRIPT_CLASS = re.compile(r'^\[gd_resource\b[^\]]*\bscript_class="([A-Za-z_][A-Za-z0-9_]*)"')
RE_FIRST_NODE = re.compile(r"\[node\b[^\]]*\](.*?)(?=\n\[|\Z)", re.S)
RE_NODE_SCRIPT = re.compile(r'script\s*=\s*ExtResource\("([^"]+)"\)')
RE_IMPORT_UID = re.compile(r'^uid="(uid://[^"]+)"', re.M)
RE_SHADER_INCLUDE = re.compile(r'^\s*#include\s+"(res://[^"]+)"', re.M)
RE_IDENT = re.compile(r"\b([A-Za-z_][A-Za-z0-9_]*)\b")
RE_TYPE_TEST = re.compile(r"\b(?:is|as)\s+(?:not\s+)?([A-Za-z_][A-Za-z0-9_]*)\b")
RE_FMT_PLACEHOLDER = re.compile(r"%(?:\([^)]+\))?[#0\- +]*(?:\d+|\*)?(?:\.(?:\d+|\*))?[a-zA-Z]|\{[^}]*\}")
RE_AUTOLOAD_SECTION = re.compile(r"^\[autoload\]\s*$", re.M)
RE_SECTION_HEADER = re.compile(r"^\[[^\]]+\]\s*$", re.M)
RE_LOAD_LEVEL_CALL = re.compile(r"\bload_level\s*\(")

RE_GD_TOKENS = re.compile(
	r'"""[\s\S]*?"""|\'\'\'[\s\S]*?\'\'\'|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|#[^\n]*'
)


def strip_gd_comments(text: str) -> str:
	def repl(match: re.Match[str]) -> str:
		tok = match.group(0)
		return "" if tok.startswith("#") else tok
	return RE_GD_TOKENS.sub(repl, text)


def strip_gd_comments_and_strings(text: str) -> str:
	return RE_GD_TOKENS.sub(" ", text)


def res_to_rel(res_path: str) -> str:
	rel = res_path[len(RES_PREFIX):].lstrip("/")
	return "src/" + rel if rel else "src"


def normalize_rel(path: str) -> str:
	return path.replace("\\", "/").lstrip("./")


def sidecar_target(rel: str) -> str | None:
	if rel.endswith(".uid"):
		return rel[:-4]
	if rel.endswith(".import"):
		return rel[:-7]
	return None


class DependencyGraph:
	def __init__(self, repo_root: Path) -> None:
		self.root = repo_root
		self.src_root = repo_root / "src"
		self.all_src_files: set[str] = set()
		self.case_files: dict[str, str] = {}
		self.class_to_file: dict[str, str] = {}
		self.uid_to_file: dict[str, str] = {}
		self.autoload_files: set[str] = set()
		self.global_files: set[str] = set(HARNESS_FILES)
		self.edges: dict[str, set[str]] = {}
		self.root_script_scenes: dict[str, set[str]] = {}
		self._build()

	def _read_text(self, rel: str) -> str | None:
		try:
			return (self.root / rel).read_text(encoding="utf-8", errors="replace")
		except OSError:
			return None

	def _build(self) -> None:
		self._scan_files()
		self._parse_project_godot()
		self._index_classes_and_uids()
		self._build_edges()
		self._expand_global_files()

	def _scan_files(self) -> None:
		if not self.src_root.is_dir():
			return
		for dirpath, dirnames, filenames in os.walk(self.src_root):
			dirnames[:] = sorted(d for d in dirnames if d != ".godot" and not d.startswith("."))
			for name in sorted(filenames):
				if name.startswith("."):
					continue
				full = Path(dirpath) / name
				rel = full.relative_to(self.root).as_posix()
				self.all_src_files.add(rel)
				if rel.startswith(CASES_REL + "/") and name.startswith("test_") and name.endswith(".gd"):
					self.case_files[Path(name).stem] = rel

	def _parse_project_godot(self) -> None:
		text = self._read_text("src/project.godot")
		if text is None:
			return
		m = RE_AUTOLOAD_SECTION.search(text)
		if not m:
			return
		rest = text[m.end():]
		next_sec = RE_SECTION_HEADER.search(rest)
		block = rest[:next_sec.start()] if next_sec else rest
		for line in block.splitlines():
			line = line.strip()
			if not line or line.startswith(";") or "=" not in line:
				continue
			_, raw_val = line.split("=", 1)
			raw_val = raw_val.strip().strip('"').lstrip("*")
			if raw_val.startswith(RES_PREFIX):
				rel = res_to_rel(raw_val)
				self.autoload_files.add(rel)
				self.global_files.add(rel)

	def _index_classes_and_uids(self) -> None:
		for rel in sorted(self.all_src_files):
			if rel.endswith(".uid"):
				target = rel[:-4]
				text = self._read_text(rel)
				if text:
					uid = text.strip()
					if uid.startswith("uid://"):
						self.uid_to_file[uid] = target
			elif rel.endswith(".import"):
				target = rel[:-7]
				text = self._read_text(rel)
				if text:
					m = RE_IMPORT_UID.search(text)
					if m:
						self.uid_to_file[m.group(1)] = target
			elif rel.endswith(".gd"):
				text = self._read_text(rel)
				if text:
					clean = strip_gd_comments(text)
					for m in RE_CLASS_NAME.finditer(clean):
						self.class_to_file[m.group(1)] = rel
			elif rel.endswith((".tscn", ".tres")):
				text = self._read_text(rel)
				if text:
					m = RE_HEADER_UID.search(text)
					if m:
						self.uid_to_file[m.group(1)] = rel

	def _resolve_res_ref(self, res_path: str) -> set[str]:
		rel = res_to_rel(res_path).rstrip("/")
		if rel == "src":
			return set()
		if rel in self.all_src_files:
			return {rel}
		full = self.root / rel
		if full.is_dir():
			prefix = rel + "/"
			return {f for f in self.all_src_files if f.startswith(prefix) and not f.endswith((".uid", ".import"))}
		if "%" in rel or "{" in rel:
			pattern = RE_FMT_PLACEHOLDER.sub("*", rel)
			matched = {f for f in self.all_src_files if fnmatch.fnmatch(f, pattern)}
			if matched:
				return matched
		# Keep unresolved path so deleting a referenced file still matches.
		return {rel}

	def _build_edges(self) -> None:
		for rel in sorted(self.all_src_files):
			if rel.endswith((".tscn", ".tres")):
				self._parse_scene_or_resource(rel)
			elif rel.endswith(".gd"):
				self._parse_script(rel)
			elif rel.endswith(".gdshader"):
				self._parse_shader(rel)

		# Link root scripts to their owning scenes so referencing a class reaches its child states/assets.
		# a script rooting several scenes (every level) is owned by none
		for script_rel, scenes in self.root_script_scenes.items():
			if len(scenes) > 1 or script_rel in self.autoload_files or script_rel in HARNESS_FILES:
				continue
			self.edges.setdefault(script_rel, set()).update(scenes)

	def _parse_scene_or_resource(self, rel: str) -> None:
		text = self._read_text(rel)
		if text is None:
			return
		deps = self.edges.setdefault(rel, set())
		ext_id_to_rel: dict[str, str] = {}

		for m in RE_EXT_RESOURCE.finditer(text):
			attrs = dict(RE_ATTR.findall(m.group(1)))
			resolved: str | None = None
			if "path" in attrs and attrs["path"].startswith(RES_PREFIX):
				for target in self._resolve_res_ref(attrs["path"]):
					deps.add(target)
					resolved = target
			if "uid" in attrs and attrs["uid"] in self.uid_to_file:
				uid_target = self.uid_to_file[attrs["uid"]]
				deps.add(uid_target)
				if resolved is None:
					resolved = uid_target
			if "id" in attrs and resolved is not None:
				ext_id_to_rel[attrs["id"]] = resolved

		if rel.endswith(".tres"):
			m_cls = RE_HEADER_SCRIPT_CLASS.search(text)
			if m_cls and m_cls.group(1) in self.class_to_file:
				deps.add(self.class_to_file[m_cls.group(1)])

		if rel.endswith(".tscn"):
			m_node = RE_FIRST_NODE.search(text)
			if m_node:
				m_sc = RE_NODE_SCRIPT.search(m_node.group(1))
				if m_sc and m_sc.group(1) in ext_id_to_rel:
					root_script = ext_id_to_rel[m_sc.group(1)]
					self.root_script_scenes.setdefault(root_script, set()).add(rel)

	def _parse_script(self, rel: str) -> None:
		text = self._read_text(rel)
		if text is None:
			return
		deps = self.edges.setdefault(rel, set())
		no_comments = strip_gd_comments(text)

		for m in RE_STRING_RES.finditer(no_comments):
			deps.update(self._resolve_res_ref(m.group(1)))

		for m in RE_STRING_UID.finditer(no_comments):
			target = self.uid_to_file.get(m.group(1))
			if target:
				deps.add(target)

		code_only = strip_gd_comments_and_strings(text)
		for m in RE_EXTENDS_CLASS.finditer(code_only):
			target = self.class_to_file.get(m.group(1))
			if target and target != rel:
				deps.add(target)

		if rel not in HARNESS_FILES:
			idents = Counter(RE_IDENT.findall(code_only))
			type_checks = Counter(RE_TYPE_TEST.findall(code_only))
			for ident in idents:
				target = self.class_to_file.get(ident)
				if not target or target == rel or target in HARNESS_FILES:
					continue
				if type_checks[ident] == idents[ident]:
					continue
				deps.add(target)
			# load_level() spawns the player through GameManager
			if RE_LOAD_LEVEL_CALL.search(code_only):
				player_scene = "src/nodes/player/player.tscn"
				if player_scene in self.all_src_files:
					deps.add(player_scene)

		# a case sweeping the catalog runs every level listed in it
		if rel.startswith(CASES_REL + "/") and "LevelCatalog.levels" in code_only:
			for m in RE_STRING_RES.finditer(self._read_text(LEVEL_LIST_REL) or ""):
				deps.update(self._resolve_res_ref(m.group(1)))

		deps.discard(rel)

	def _parse_shader(self, rel: str) -> None:
		text = self._read_text(rel)
		if text is None:
			return
		deps = self.edges.setdefault(rel, set())
		for m in RE_SHADER_INCLUDE.finditer(text):
			deps.update(self._resolve_res_ref(m.group(1)))

	def _expand_global_files(self) -> None:
		# Files instantiated at engine startup by autoloads affect every run.
		startup_autoloads = {
			f for f in self.autoload_files
			if not f.endswith("scene_manager.gd") and not f.endswith("game_manager.gd")
		}
		queue: deque[str] = deque(startup_autoloads)
		seen = set(self.global_files)
		while queue:
			cur = queue.popleft()
			for nxt in self.edges.get(cur, ()):
				if nxt not in seen:
					seen.add(nxt)
					self.global_files.add(nxt)
					queue.append(nxt)

	def is_global_trigger(self, rel: str) -> bool:
		if rel in self.global_files:
			return True
		if any(rel.startswith(prefix) for prefix in GLOBAL_DIRS):
			return True
		if rel.startswith("src/core/autoloads/"):
			return True
		target = sidecar_target(rel)
		if target and target in self.global_files:
			return True
		return False

	def closure_paths(self, start: str) -> dict[str, list[str]]:
		"""Return shortest dependency chain from start to every reachable node."""
		paths: dict[str, list[str]] = {start: [start]}
		queue: deque[str] = deque([start])
		while queue:
			cur = queue.popleft()
			for nxt in sorted(self.edges.get(cur, ())):
				if nxt not in paths:
					paths[nxt] = paths[cur] + [nxt]
					queue.append(nxt)
		return paths

	def select_cases(self, changed_files: list[str]) -> list[tuple[str, str]]:
		normalized = sorted({normalize_rel(f) for f in changed_files if f.strip()})
		if not normalized:
			return []

		# 1. Global triggers select every case.
		for rel in normalized:
			if self.is_global_trigger(rel):
				reason = f"{rel} (global)"
				return [(name, reason) for name in sorted(self.case_files)]

		# Expand sidecar changes (.uid / .import) to their owning file, keeping original label.
		effective_changed: dict[str, str] = {}
		deleted_src_code: list[str] = []
		for rel in normalized:
			effective_changed[rel] = rel
			target = sidecar_target(rel)
			if target:
				effective_changed.setdefault(target, rel)
			if rel.startswith("src/") and not (self.root / rel).exists():
				if Path(rel).suffix in SRC_CODE_EXTS:
					deleted_src_code.append(rel)

		selected: list[tuple[str, str]] = []
		matched_deleted: set[str] = set()

		for case_name in sorted(self.case_files):
			case_rel = self.case_files[case_name]
			if case_rel in effective_changed:
				selected.append((case_name, f"{effective_changed[case_rel]} (changed)"))
				continue
			paths = self.closure_paths(case_rel)
			best_chain: list[str] | None = None
			best_changed: str | None = None
			for node, orig in effective_changed.items():
				if node in paths:
					chain = paths[node]
					if node in deleted_src_code:
						matched_deleted.add(node)
					if best_chain is None or len(chain) < len(best_chain):
						best_chain = chain
						best_changed = orig
			if best_chain is not None and best_changed is not None:
				selected.append((case_name, _format_reason(best_changed, best_chain)))

		# a deleted file may have been referenced by class_name or uid
		unmatched_deleted = [d for d in deleted_src_code if d not in matched_deleted]
		if unmatched_deleted:
			reason = f"{unmatched_deleted[0]} (deleted, selecting all conservatively)"
			return [(name, reason) for name in sorted(self.case_files)]

		return selected


def _format_reason(changed: str, chain: list[str]) -> str:
	# chain[0] is the test case, chain[-1] is the matched dependency node.
	intermediates = chain[1:-1]
	if not intermediates:
		return changed
	if len(intermediates) <= 2:
		via = " -> ".join(intermediates)
	else:
		via = f"{intermediates[0]} -> ... -> {intermediates[-1]}"
	return f"{changed} (via {via})"


def run_git(repo_root: Path, *args: str, check: bool = True) -> subprocess.CompletedProcess[str]:
	return subprocess.run(
		["git", "-c", "core.quotepath=false", *args],
		cwd=repo_root,
		text=True,
		capture_output=True,
		check=check,
	)


def resolve_default_ref(repo_root: Path) -> str | None:
	branch_proc = run_git(repo_root, "rev-parse", "--abbrev-ref", "HEAD", check=False)
	branch = branch_proc.stdout.strip() if branch_proc.returncode == 0 else ""

	if branch and branch != "gh_main":
		verify = run_git(repo_root, "rev-parse", "--verify", "--quiet", "gh_main", check=False)
		if verify.returncode == 0:
			mb = run_git(repo_root, "merge-base", "HEAD", "gh_main", check=False)
			if mb.returncode == 0 and mb.stdout.strip():
				return mb.stdout.strip()

	verify_prev = run_git(repo_root, "rev-parse", "--verify", "--quiet", "HEAD~1", check=False)
	if verify_prev.returncode == 0:
		return "HEAD~1"
	return None


def git_changed_files(repo_root: Path, ref: str | None) -> tuple[list[str], str]:
	if ref is None:
		base = resolve_default_ref(repo_root)
		if base is None:
			return [], ""
		base_label = base
	else:
		verify = run_git(repo_root, "rev-parse", "--verify", "--quiet", ref, check=False)
		if verify.returncode != 0:
			raise RuntimeError(f"git ref not found: {ref}")
		mb = run_git(repo_root, "merge-base", "HEAD", ref, check=False)
		base = mb.stdout.strip() if mb.returncode == 0 and mb.stdout.strip() else ref
		base_label = ref

	changed: set[str] = set()
	# Committed changes since base.
	diff_committed = run_git(repo_root, "diff", "--name-only", "--no-renames", base, "HEAD")
	changed.update(line for line in diff_committed.stdout.splitlines() if line.strip())
	# Staged + unstaged tracked changes.
	diff_work = run_git(repo_root, "diff", "--name-only", "--no-renames", "HEAD")
	changed.update(line for line in diff_work.stdout.splitlines() if line.strip())
	diff_cached = run_git(repo_root, "diff", "--name-only", "--no-renames", "--cached")
	changed.update(line for line in diff_cached.stdout.splitlines() if line.strip())
	# Untracked files (respecting .gitignore).
	untracked = run_git(repo_root, "ls-files", "--others", "--exclude-standard")
	changed.update(line for line in untracked.stdout.splitlines() if line.strip())

	return sorted(changed), base_label


def run_self_check(repo_root: Path) -> int:
	failures: list[str] = []

	def expect(cond: bool, msg: str) -> None:
		if not cond:
			failures.append(msg)

	# 1. Synthetic mini-repo covering all edge types.
	with tempfile.TemporaryDirectory() as tmp:
		root = Path(tmp)
		files = {
			"src/project.godot": '[autoload]\nGameManager="*res://core/game_manager.gd"\n',
			"src/core/game_manager.gd": "extends Node\n",
			"src/tests/trials_test.gd": "class_name TrialsTest\nextends Node\nfunc load_level(_p: String) -> void:\n\tpass\n",
			"src/tests/cases/base_helper.gd": 'extends TrialsTest\nconst RES := preload("res://things/helper_dep.gd")\n',
			"src/things/helper_dep.gd": "extends Node\n",
			"src/things/widget.gd": "extends Node2D\nclass_name Widget\n",
			"src/things/widget_state.gd": "extends Node\n",
			"src/things/widget_state.gd.uid": "uid://widgetstate1\n",
			"src/things/widget_icon.svg": "<svg/>\n",
			"src/things/widget_icon.svg.import": '[remap]\nuid="uid://widgeticon1"\n',
			"src/things/Widget.tscn": (
				'[gd_scene format=3 uid="uid://widgetscene1"]\n'
				'[ext_resource type="Script" path="res://things/widget.gd" id="1"]\n'
				'[ext_resource type="Script" uid="uid://widgetstate1" id="2"]\n'
				'[ext_resource type="Texture2D" uid="uid://widgeticon1" id="3"]\n'
				'[node name="Widget" type="Node2D"]\nscript = ExtResource("1")\n'
			),
			"src/shaders/sky.gdshader": "shader_type canvas_item;\n",
			"src/sprites/tile_a.svg": "<svg/>\n",
			"src/things/loader.gd": 'extends Node\nconst FMT := "res://sprites/tile_%s.svg"\n',
			"src/tests/cases/test_alpha.gd": 'extends "res://tests/cases/base_helper.gd"\nvar w: Widget\n',
			"src/tests/cases/test_beta.gd": 'extends TrialsTest\nconst S := "res://shaders/"\nconst L := preload("res://things/loader.gd")\n',
			"src/tests/cases/test_gamma.gd": "extends TrialsTest\nfunc test_ok() -> void:\n\tpass\n",
			"src/core/run/levels.tres": '[gd_resource format=3]\n[sub_resource type="Resource" id="1"]\npath = "res://levels/One.tscn"\n',
			"src/levels/manager.gd": "extends Node\nclass_name Manager\n",
			"src/levels/One.tscn": '[gd_scene format=3]\n[ext_resource type="Script" path="res://levels/manager.gd" id="1"]\n[node name="One" type="Node"]\nscript = ExtResource("1")\n',
			"src/levels/Two.tscn": '[gd_scene format=3]\n[ext_resource type="Script" path="res://levels/manager.gd" id="1"]\n[node name="Two" type="Node"]\nscript = ExtResource("1")\n',
			"src/tests/cases/test_delta.gd": "extends TrialsTest\nvar m: Manager\n",
			"src/tests/cases/test_sweep.gd": "extends TrialsTest\nvar all := LevelCatalog.levels\n",
		}
		for rel, content in files.items():
			p = root / rel
			p.parent.mkdir(parents=True, exist_ok=True)
			p.write_text(content, encoding="utf-8")

		g = DependencyGraph(root)
		every = sorted(g.case_files)

		def names(changed: list[str]) -> list[str]:
			return [n for n, _ in g.select_cases(changed)]

		expect(names(["README.md"]) == [], "non-src file selects nothing")
		expect(names(["src/project.godot"]) == every, "project.godot selects all")
		expect(names(["src/core/game_manager.gd"]) == every, "autoload selects all")
		expect(names(["tools/test.sh"]) == every, "tools/ selects all")
		expect(names(["src/tests/trials_test.gd"]) == every, "harness selects all")
		expect(names(["src/things/helper_dep.gd"]) == ["test_alpha"], "path extends + preload")
		expect(names(["src/things/widget_state.gd"]) == ["test_alpha"], "class_name -> root scene -> uid ext_resource")
		expect(names(["src/things/widget_icon.svg"]) == ["test_alpha"], "scene -> .import uid -> asset")
		expect(names(["src/shaders/sky.gdshader"]) == ["test_beta"], "directory res:// reference")
		expect(names(["src/sprites/tile_a.svg"]) == ["test_beta"], "format string glob res:// reference")
		expect(names(["src/tests/cases/test_gamma.gd"]) == ["test_gamma"], "direct test edit")
		expect(names(["src/things/gone.gd"]) == every, "unreferenced deleted script is conservative")
		expect(names(["src/levels/Two.tscn"]) == [], "a script shared by scenes does not reach them")
		expect(names(["src/levels/One.tscn"]) == ["test_sweep"], "a catalog sweep reaches the listed levels")
		expect(names(["src/levels/manager.gd"]) == ["test_delta", "test_sweep"], "the shared script itself is still reached")

	# 2. Real repo sanity checks.
	real = DependencyGraph(repo_root)
	all_count = len(real.case_files)
	expect(all_count >= 50, f"expected >= 50 cases in repo, got {all_count}")

	def real_names(changed: list[str]) -> set[str]:
		return {n for n, _ in real.select_cases(changed)}

	expect(len(real_names(["README.md"])) == 0, "real: README selects 0")
	expect(len(real_names(["src/project.godot"])) == all_count, "real: project.godot selects all")
	expect(len(real_names(["src/core/autoloads/game_manager.gd"])) == all_count, "real: autoload selects all")
	expect(len(real_names(["tools/test.sh"])) == all_count, "real: tools/test.sh selects all")
	expect(real_names(["src/tests/cases/test_coyote_time.gd"]) == {"test_coyote_time"}, "real: single test file")

	echo_sel = real_names(["src/nodes/enemy/echo/echo.gd"])
	expect(
		{"test_echo_replay", "test_echo_rules"}.issubset(echo_sel) and len(echo_sel) < 30,
		f"real: echo.gd selects echo subset ({len(echo_sel)})",
	)

	tide_sel = real_names(["src/nodes/environment/hazards/tide/tide.gd"])
	expect(
		"test_tide" in tide_sel and "test_coyote_time" not in tide_sel and len(tide_sel) < 30,
		f"real: tide.gd selects tide subset ({len(tide_sel)})",
	)

	level8_sel = real_names(["src/levels/level08/Level08.tscn"])
	expect(
		{"test_guides", "test_smoke"}.issubset(level8_sel) and len(level8_sel) < 20,
		f"real: Level08.tscn selects small set ({len(level8_sel)})",
	)

	settings_sel = real_names(["src/ui/settings_screen/settings_screen.gd"])
	expect(
		"test_settings" in settings_sel and "test_coyote_time" not in settings_sel and len(settings_sel) < 10,
		f"real: settings_screen.gd selects small set ({len(settings_sel)})",
	)

	jump_sel = real_names(["src/nodes/player/states/state_jump.gd"])
	expect(
		"test_coyote_time" in jump_sel and "test_settings" not in jump_sel,
		f"real: player state_jump selects player tests ({len(jump_sel)})",
	)

	shader_files = sorted(f for f in real.all_src_files if f.startswith("src/assets/shaders/") and f.endswith(".gdshader"))
	if shader_files:
		shader_sel = real_names([shader_files[0]])
		expect("test_background" in shader_sel, f"real: shader {shader_files[0]} selects test_background")

	if failures:
		for f in failures:
			print("SELF-CHECK FAIL:", f, file=sys.stderr)
		return 1
	print(f"SELF-CHECK PASS ({all_count} repo cases, graph nodes={len(real.edges)}, classes={len(real.class_to_file)}, uids={len(real.uid_to_file)})")
	return 0


def main(argv: list[str] | None = None) -> int:
	parser = argparse.ArgumentParser(description="List Godot test cases affected by changed files.")
	parser.add_argument("--ref", default=None, help="Git ref to diff against (default: merge-base with gh_main, else HEAD~1).")
	parser.add_argument("--files", nargs="*", default=None, help="Explicit changed file paths instead of querying git.")
	parser.add_argument("--names-only", action="store_true", help="Print only selected case names, one per line.")
	parser.add_argument("--self-check", action="store_true", help="Run built-in self-check and exit.")
	args = parser.parse_args(argv)

	repo_root = Path(__file__).resolve().parent.parent
	if args.self_check:
		return run_self_check(repo_root)

	graph = DependencyGraph(repo_root)

	if args.files is not None:
		changed = args.files
	else:
		try:
			changed, base_label = git_changed_files(repo_root, args.ref)
		except RuntimeError as exc:
			print(f"affected_tests.py: {exc}", file=sys.stderr)
			return 2
		if not base_label and not changed:
			# shallow clone without a parent: select all
			selected = [(name, "no git parent commit (conservative)") for name in sorted(graph.case_files)]
			_print_selected(selected, args.names_only)
			return 0

	selected = graph.select_cases(changed)
	_print_selected(selected, args.names_only)
	return 0


def _print_selected(selected: list[tuple[str, str]], names_only: bool) -> None:
	for name, reason in selected:
		if names_only:
			print(name)
		else:
			print(f"{name}: {reason}")


if __name__ == "__main__":
	raise SystemExit(main())
