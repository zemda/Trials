class_name HoundLunge
extends FSMState

var hit := false

var _ticks := 0
var _left_floor := false


func _enter() -> void:
	_ticks = 0
	_left_floor = false
	hit = false
	host.velocity = host.lunge_velocity()


func update(_delta: float) -> void:
	_ticks += 1
	if not host.is_on_floor():
		_left_floor = true
	if hit:
		return
	var player: Player = host.target()
	if player != null and host.touches_player(player):
		hit = true
		host.catch_player(player)
		host.velocity.x *= Hound.IMPACT_KEEP


func _transition() -> int:
	if (_left_floor and host.is_on_floor()) or _ticks >= host.lunge_ticks():
		return states.RECOVER
	return states.NONE


func pose(rig: HoundRig, _moved: float, _accel: float) -> void:
	rig.pose_air(true)
