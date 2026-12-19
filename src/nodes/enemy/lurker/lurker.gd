class_name LurkingEnemy
extends Enemy

const CEILING_REACH := 112.0
# drop odds were tuned as chances per tick at 60 ticks/s
const TUNED_TICKS_PER_SECOND := 60.0

## Lets go of its ceiling to chase a player it sees.
@export var can_stop_lurking: bool = false

var home := Vector2.ZERO:
	set(value):
		home = value
		_has_home = true
var ceiling := Vector2.ZERO
var has_ceiling := false

var _has_home := false


func _physics_process(delta: float) -> void:
	# a respawned lurker gets its position after _ready
	if not _has_home:
		home = global_position
	super._physics_process(delta)
	sprite.play(&"run" if velocity != Vector2.ZERO else &"idle")


func is_hanging() -> bool:
	return fsm.current_state != null and fsm.current_state.state_name == &"LURKING"


func find_ceiling() -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2.UP * CEILING_REACH)
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		ceiling = hit.position
		has_ceiling = true
	return not hit.is_empty()


func forget_ceiling() -> void:
	has_ceiling = false


static func rolls(odds_per_tick: float, delta: float) -> bool:
	return randf() < chance_over(odds_per_tick, delta)


static func chance_over(odds_per_tick: float, delta: float) -> float:
	return 1.0 - pow(1.0 - clampf(odds_per_tick, 0.0, 1.0), delta * TUNED_TICKS_PER_SECOND)
