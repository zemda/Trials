extends EnemyMove

const LANDING_STEP := 15
const LANDING_DEPTH := 120
const CHASE_ODDS := 0.01

var _chase := false


func _enter() -> void:
	_chase = false
	for drop in range(0, LANDING_DEPTH, LANDING_STEP):
		if move_to(host.home + Vector2(0, drop)):
			return
	move_to(host.home, true)


func _exit() -> void:
	stop_navigation()


func update(delta: float) -> void:
	follow_route(delta)
	_chase = host.vision.notices_within(PlayerVision.NOTICE_RANGE * 0.5) and LurkingEnemy.rolls(CHASE_ODDS, delta)


func _transition() -> int:
	if _chase:
		return states.CHASING
	if host.has_ceiling:
		return states.ATTACHING_CEILING
	if is_navigating():
		return states.NONE
	return states.ATTACHING_CEILING if host.find_ceiling() else states.IDLE
