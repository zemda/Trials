extends FSMState

const DROP_ODDS_SCALE := 0.2

@export_range(0.0, 1.0) var chase_chance: float = 0.02
@export_range(1.0, 1000.0) var detection_distance_bonus: float = 48.0

var _drop := false


func _enter() -> void:
	_drop = false
	host._gravity_enabled = false
	host.velocity = Vector2.ZERO
	host.create_motion_tween().tween_property(host.sprite, "rotation_degrees", 180, 0.3)


func _exit() -> void:
	host._gravity_enabled = true
	host.velocity.y = 10
	host.create_motion_tween().tween_property(host.sprite, "rotation_degrees", 0, 0.3)


func update(delta: float) -> void:
	host.velocity = Vector2.ZERO
	if host.weapon != null:
		host.weapon.try_fire()
	_drop = host.can_stop_lurking and host.vision.notices_within(PlayerVision.NOTICE_RANGE) \
			and LurkingEnemy.rolls(_drop_odds(), delta)


func _transition() -> int:
	return states.CHASING if _drop else states.NONE


func _drop_odds() -> float:
	var below: Vector2 = host.vision.player_position - host.global_position
	var odds := chase_chance * DROP_ODDS_SCALE
	return odds * 2.0 if absf(below.x) < detection_distance_bonus and below.y > 0.0 else odds
