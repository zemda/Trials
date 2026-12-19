extends FSMState

var _jumped: bool = false
var _attached: bool = false


func _enter() -> void:
	_jumped = false
	_attached = false


func update(_delta: float) -> void:
	var ceiling: Vector2 = host.ceiling
	if _jumped:
		_attached = absf(host.global_position.y - ceiling.y) < 10.0
		return
	if not host.is_on_floor() or absf(host.global_position.x - ceiling.x) >= 16.0:
		return
	_jumped = true
	host.velocity.y = -host.jump_speed * 1.2
	if absf(host.global_position.x - ceiling.x) > 5.0:
		host.velocity.x = (ceiling.x - host.global_position.x) * 3.0
	host.create_motion_tween().tween_property(host.sprite, "rotation_degrees", 180, 0.3)


func _exit() -> void:
	host.forget_ceiling()


func _transition() -> int:
	if _attached:
		return states.LURKING
	if host.vision.sees_player and host.vision.player_distance() <= PlayerVision.NOTICE_RANGE:
		return states.CHASING
	return states.NONE
