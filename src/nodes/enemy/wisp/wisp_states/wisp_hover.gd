extends FSMState

## share of a rise one is ahead for each pixel of its home
const APART := Vector2(0.618, 0.414) / 16.0

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	host.velocity = Vector2.ZERO
	host.aim_locked = false


func update(delta: float) -> void:
	_time += delta
	host.global_position = host.home + Vector2(0.0, sin(_rises() * TAU) * host.bob_height)


func _transition() -> int:
	if host.cooldown_left > 0.0:
		return states.NONE
	var target: Player = host.get_target()
	if target == null:
		return states.NONE
	if host.global_position.distance_to(host.target_point(target)) > host.sight_range:
		return states.NONE
	if not host.can_see(target):
		return states.NONE
	return states.AIM


## of one rise and fall
func progress() -> float:
	return fposmod(_rises(), 1.0)


## out of its place, so two beside each other part and a restart does the same. eased in, it starts at home
func _rises() -> float:
	var rises: float = _time / maxf(host.bob_period, 0.01)
	var own := fposmod(host.home.dot(APART), 1.0) - 0.5
	return rises + own * smoothstep(0.0, 1.0, rises)
