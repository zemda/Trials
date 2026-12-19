class_name EnemyIdle
extends FSMState

const MIN_IDLE_TIME := 2.0
const MAX_IDLE_TIME := 5.0

var _idle_timer: float = 0.0
var _idle_duration: float = 0.0


func _enter() -> void:
	host.velocity.x = 0
	_idle_timer = 0.0
	_idle_duration = randf_range(MIN_IDLE_TIME, MAX_IDLE_TIME)


func update(delta: float) -> void:
	host.velocity.x = 0
	_idle_timer += delta


func _transition() -> int:
	if host.vision.notices_within(PlayerVision.NOTICE_RANGE):
		return states.CHASING
	return states.NONE
