#!/bin/sh
# headless runs don't refresh the class cache, so re-import when scripts were added or removed

ROOT=$(cd "$(dirname "$0")/.." && pwd)
STAMP="$ROOT/src/.godot/.test_scripts"
SCRIPTS=$(cd "$ROOT/src" && find . -name "*.gd" ! -path "./.godot/*" | LC_ALL=C sort | cksum)

if [ "$(cat "$STAMP" 2>/dev/null)" != "$SCRIPTS" ]; then
	# first import of a fresh checkout misses some UIDs, the second is clean
	"$ROOT/tools/godot.sh" --headless --import >/dev/null 2>&1
	"$ROOT/tools/godot.sh" --headless --import >/dev/null 2>&1
	mkdir -p "$ROOT/src/.godot"
	printf '%s\n' "$SCRIPTS" >"$STAMP"
fi
