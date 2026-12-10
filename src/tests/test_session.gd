class_name TestSession
extends Node
## Discovers and runs the test cases in res://tests/cases.
##
## A case is a script that extends TrialsTest; every method whose name starts
## with "test_" is one test and may be a coroutine. Command line (after "--"):
##   --filter=<text>   run only tests whose "<file>.<method>" contains <text>
##
## Output protocol, one line each, for scripts that parse the log:
##   RUN <test>, PASS <test>, FAIL <test>: <message>, METRIC <test> <key>=<value>
##   TEST_SUMMARY {json}
## The process exits with 0 when no check failed, 1 otherwise, 2 on a hang.

const CASES_DIR := "res://tests/cases"
## A single test may simulate at most this many physics frames (20 minutes at 60 Hz).
const WATCHDOG_FRAMES := 72000

var _filter := ""
var _current_test := ""
var _failures: Array[String] = []
var _metrics := {}
var _tests_run := 0
var _tests_failed := 0
var _frames_in_test := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--filter="):
			_filter = argument.trim_prefix("--filter=")
	_run.call_deferred()


func _physics_process(_delta: float) -> void:
	if _current_test == "":
		return
	_frames_in_test += 1
	if _frames_in_test > WATCHDOG_FRAMES:
		print("FAIL ", _current_test, ": watchdog, the test did not finish in ", WATCHDOG_FRAMES, " physics frames")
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
		for method in script.get_script_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			var test_name := case_name + "." + method_name
			if _filter != "" and not test_name.contains(_filter):
				continue
			await _run_test(script, case_name, method_name, test_name)

	_report()
	get_tree().quit(0 if _failures.is_empty() else 1)


func _run_test(script: GDScript, case_name: String, method_name: String, test_name: String) -> void:
	# A fresh case node per test keeps state from leaking between tests.
	var case: TrialsTest = script.new()
	case.name = case_name
	case.session = self
	add_child(case)

	_current_test = test_name
	_frames_in_test = 0
	var failures_before := _failures.size()
	print("RUN  ", test_name)

	await case.call(method_name)
	await case.release_inputs()

	_tests_run += 1
	if _failures.size() == failures_before:
		print("PASS ", test_name)
	else:
		_tests_failed += 1

	_current_test = ""
	case.queue_free()
	await get_tree().process_frame


func _case_files() -> Array[String]:
	var files: Array[String] = []
	for file in DirAccess.get_files_at(CASES_DIR):
		if file.begins_with("test_") and file.ends_with(".gd"):
			files.append(CASES_DIR.path_join(file))
	files.sort()
	return files


func _report() -> void:
	var summary := {
		"tests": _tests_run,
		"failed": _tests_failed,
		"failures": _failures,
		"metrics": _metrics,
	}
	print("TEST_SUMMARY ", JSON.stringify(summary))
