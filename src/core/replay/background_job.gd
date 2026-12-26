class_name BackgroundJob
extends RefCounted

const NONE := -1

var _task := NONE
var _result: Variant
# a Callable does not keep its object alive
var _worker: Variant


func _notification(what: int) -> void:
	# too late to call finish()
	if what == NOTIFICATION_PREDELETE and _task != NONE:
		WorkerThreadPool.wait_for_task_completion(_task)


func start(job: Callable, urgent := false) -> void:
	finish()
	_worker = job.get_object()
	_task = WorkerThreadPool.add_task(_work.bind(job), urgent)


func is_running() -> bool:
	return _task != NONE and not WorkerThreadPool.is_task_completed(_task)


func finish() -> Variant:
	if _task != NONE:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = NONE
	var result: Variant = _result
	_result = null
	_worker = null
	return result


func _work(job: Callable) -> void:
	_result = job.call()
