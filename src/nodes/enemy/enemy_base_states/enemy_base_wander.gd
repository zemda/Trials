class_name EnemyWander
extends EnemyMove

const MIN_DISTANCE := 5.0 * 16.0
const MAX_DISTANCE := 20.0 * 16.0
const MAX_RISE := 10.0 * 16.0
const SHRINK_TRIES := 20
const RISE_TRIES := 5

var _home := Vector2.ZERO
var _has_home := false
var _last_side := 2


func _enter() -> void:
	if not _has_home:
		_home = host.global_position
		_has_home = true
	if host.global_position.distance_to(_home) > MAX_DISTANCE / 2.0:
		_go_home()
	else:
		_pick_target()


func _exit() -> void:
	stop_navigation()


func update(delta: float) -> void:
	follow_route(delta)


func _transition() -> int:
	if host.vision.notices_within(PlayerVision.NOTICE_RANGE) and host.is_on_floor():
		return states.CHASING
	if not is_navigating() and host.is_on_floor():
		return states.IDLE
	return states.NONE


# -1 left of home, 0 home, 1 right of home, never the same twice in a row
func _pick_target() -> void:
	var sides: Array[int] = [-1, 0, 1]
	sides.erase(_last_side)
	sides.shuffle()
	_last_side = sides[0]
	if _last_side == 0 or not _try_side(_last_side):
		_go_home()


func _go_home() -> void:
	if not move_to(_home):
		_try_any_side()
	_last_side = 0


func _try_side(side: int) -> bool:
	var target_x := _home.x + side * randf_range(MIN_DISTANCE, MAX_DISTANCE)
	for i in SHRINK_TRIES:
		var x := lerpf(_home.x, target_x, 1.0 - i * 0.05)
		for j in RISE_TRIES:
			var rise := 0.0 if j == 0 else randf_range(0.1, 1.0)
			if move_to(Vector2(x, _home.y - MAX_RISE * rise)):
				return true
	return false


func _try_any_side() -> void:
	var sides: Array[int] = [-1, 1]
	sides.shuffle()
	for side in sides:
		if _try_side(side):
			return
	_clear_path()
