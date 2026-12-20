class_name TestSession
extends Node

const CASES_DIR := "res://tests/cases"
const WATCHDOG_FRAMES := 72000

var watchdog_frames := WATCHDOG_FRAMES

var _filter := ""
var _has_cases_filter := false
var _allowed_cases := {}
var _shard_index := 1
var _shard_total := 1
var _current_test := ""
var _failures: Array[String] = []
var _metrics := {}
var _durations_ms := {}
var _case_durations_ms := {}
var _tests_run := 0
var _tests_failed := 0
var _frames_in_test := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--filter="):
			_filter = argument.trim_prefix("--filter=")
		elif argument.begins_with("--cases="):
			_has_cases_filter = true
			for item in argument.trim_prefix("--cases=").split(",", false):
				_add_allowed_case(item)
		elif argument.begins_with("--cases-file="):
			_has_cases_filter = true
			if not _load_cases_file(argument.trim_prefix("--cases-file=")):
				return
		elif argument.begins_with("--shard="):
			if not _parse_shard(argument.trim_prefix("--shard=")):
				return
	_run.call_deferred()


func _add_allowed_case(raw: String) -> void:
	var name_clean := raw.strip_edges()
	if name_clean == "" or name_clean.begins_with("#"):
		return
	var base := name_clean.get_file().get_basename()
	_allowed_cases[base] = true


func _load_cases_file(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		print("FAIL TestSession: could not open cases file ", path)
		get_tree().quit(2)
		return false
	while not file.eof_reached():
		_add_allowed_case(file.get_line())
	return true


func _parse_shard(spec: String) -> bool:
	var parts := spec.split("/")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		print("FAIL TestSession: invalid --shard=", spec)
		get_tree().quit(2)
		return false
	_shard_index = int(parts[0])
	_shard_total = int(parts[1])
	if _shard_total < 1 or _shard_index < 1 or _shard_index > _shard_total:
		print("FAIL TestSession: shard out of range ", spec)
		get_tree().quit(2)
		return false
	return true


func _physics_process(_delta: float) -> void:
	if _current_test == "":
		return
	_frames_in_test += 1
	if _frames_in_test > watchdog_frames:
		print("FAIL ", _current_test, ": watchdog, the test did not finish in ", watchdog_frames, " physics frames")
		get_tree().quit(2)


func record_failure(message: String) -> void:
	_failures.append(_current_test + ": " + message)
	print("FAIL ", _current_test, ": ", message)


func record_metric(key: String, value: Variant) -> void:
	if not _metrics.has(_current_test):
		_metrics[_current_test] = {}
	_metrics[_current_test][key] = value
	print("METRIC ", _current_test, " ", key, "=", value)


func _run() -> void:
	for file in _case_files():
		var script: GDScript = load(file)
		if script == null:
			_failures.append(file + ": script failed to load")
			print("FAIL ", file, ": script failed to load")
			continue

		var case_name := file.get_file().get_basename()
		var case_started_ms := Time.get_ticks_msec()
		var ran_in_case := 0
		for method in script.get_script_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			var test_name := case_name + "." + method_name
			if _filter != "" and not test_name.contains(_filter):
				continue
			await _run_test(script, case_name, method_name, test_name)
			ran_in_case += 1
		if ran_in_case > 0:
			var case_elapsed_ms := Time.get_ticks_msec() - case_started_ms
			_case_durations_ms[case_name] = case_elapsed_ms
			print("CASE %s %.2fs (%d tests)" % [case_name, case_elapsed_ms / 1000.0, ran_in_case])

	_report()
	get_tree().quit(0 if _failures.is_empty() else 1)


func _run_test(script: GDScript, case_name: String, method_name: String, test_name: String) -> void:
	var case: TrialsTest = script.new()
	case.name = case_name
	case.session = self
	add_child(case)

	get_tree().paused = false
	Engine.time_scale = 1.0
	_current_test = test_name
	_frames_in_test = 0
	watchdog_frames = WATCHDOG_FRAMES
	var failures_before := _failures.size()
	var started_ms := Time.get_ticks_msec()
	print("RUN  ", test_name)

	await case.call(method_name)
	await case.release_inputs()

	var elapsed_ms := Time.get_ticks_msec() - started_ms
	_durations_ms[test_name] = elapsed_ms
	_tests_run += 1
	if _failures.size() == failures_before:
		print("PASS %s (%.2fs)" % [test_name, elapsed_ms / 1000.0])
	else:
		print("DONE %s FAIL (%.2fs)" % [test_name, elapsed_ms / 1000.0])
		_tests_failed += 1

	_current_test = ""
	case.queue_free()
	await get_tree().process_frame


func _case_files() -> Array[String]:
	var files: Array[String] = []
	for file in DirAccess.get_files_at(CASES_DIR):
		if file.begins_with("test_") and file.ends_with(".gd"):
			if _has_cases_filter and not _allowed_cases.has(file.get_basename()):
				continue
			files.append(CASES_DIR.path_join(file))
	files.sort()
	if _shard_total <= 1:
		return files
	var sharded: Array[String] = []
	for i in files.size():
		if (i % _shard_total) == (_shard_index - 1):
			sharded.append(files[i])
	return sharded


func _report() -> void:
	var summary := {
		"tests": _tests_run,
		"failed": _tests_failed,
		"failures": _failures,
		"metrics": _metrics,
		"durations_ms": _durations_ms,
		"case_durations_ms": _case_durations_ms,
	}
	print("TEST_SUMMARY ", JSON.stringify(summary))
