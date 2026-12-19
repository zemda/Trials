class_name RamReturn
extends EnemyMove

var _done := false


func _ready() -> void:
	navigation_finished.connect(_finish)
	navigation_failed.connect(_finish)


func _enter() -> void:
	_done = false
	if not move_to(host.home):
		_done = true


func _exit() -> void:
	stop_navigation()


func update(delta: float) -> void:
	host.advance(delta)
	follow_route(delta)
	if absf(host.velocity.x) > 1.0:
		host.facing = 1 if host.velocity.x > 0.0 else -1


func _plan() -> bool:
	if not super._plan():
		return false
	if host.route_crosses_blocks(route):
		return _fail("a cracked block is in the way")
	return true


func _finish() -> void:
	_done = true


func _transition() -> int:
	if host.is_on_floor() and host.sees_target():
		return states.WINDUP
	if _done or not is_navigating():
		return states.IDLE
	return states.NONE
