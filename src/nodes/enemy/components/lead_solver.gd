class_name LeadSolver
extends RefCounted

const MAX_LEAD: float = 120.0
const PASSES: int = 3
const STEPS: int = 6
const BODY_SKIN: float = 1.0
const FLOOR_PROBE: float = 3.0
const CHEST_OFFSET: Vector2 = Vector2(0.0, -16.0)

var _query := PhysicsShapeQueryParameters2D.new()


## where to aim so a shot with this arc meets the player's chest if they keep going
func target(from: Vector2, player: Player, lead: float, arc: float, pull: float, mask: int, space: PhysicsDirectSpaceState2D, tick: float) -> Vector2:
	var chest := player.global_position + CHEST_OFFSET
	if lead <= 0.0:
		return chest
	var aim := chest
	for i in PASSES:
		var seconds := Projectile.flight_ticks(from, aim, arc, pull, tick) * tick
		aim = chest + _travel(player, seconds, mask, space) * lead
	return aim


func _travel(player: Player, seconds: float, mask: int, space: PhysicsDirectSpaceState2D) -> Vector2:
	var body: CollisionShape2D = player.get_node("CollisionShape2D")
	_query.shape_rid = body.shape.get_rid()
	_query.collision_mask = mask
	# kept off every surface, a cast ignores what the shape already touches
	var start := body.global_position + Vector2.UP * BODY_SKIN
	var velocity := player.velocity
	var data: PlayerMovementData = player.movement_data
	var gravity: float = player.get_gravity().y * data.gravity_scale
	var gliding: bool = player.fsm.current_state.state_name == &"GLIDE"
	if gliding:
		gravity *= data.glide_gravity_scale
	var grounded := player.is_on_floor()
	var travelled := Vector2.ZERO
	var step_seconds := seconds / STEPS
	var windy := WindZone.any()
	for i in STEPS:
		if windy and not grounded:
			var frame := Engine.get_physics_frames() + roundi(i * step_seconds * Engine.physics_ticks_per_second)
			var wind := WindZone.wind_at(start + travelled, frame)
			velocity += wind * (data.glide_wind_scale if gliding else 1.0) * step_seconds
		if grounded:
			var along := Vector2(velocity.x * step_seconds, 0.0)
			travelled += along * _cast(space, start + travelled, along)
			if _cast(space, start + travelled, Vector2.DOWN * FLOOR_PROBE) == 1.0:
				grounded = false
				velocity.y = 0.0
			continue
		var step := velocity * step_seconds + Vector2(0.0, 0.5 * gravity * step_seconds * step_seconds)
		velocity.y += gravity * step_seconds
		if gliding:
			velocity.y = clampf(velocity.y, -data.glide_rise_speed, data.glide_fall_speed)
		var moved := _cast(space, start + travelled, step)
		travelled += step * moved
		if moved == 1.0:
			continue
		travelled -= step.limit_length(BODY_SKIN)
		if _cast(space, start + travelled, Vector2.DOWN * FLOOR_PROBE) < 1.0:
			grounded = true
		elif _cast(space, start + travelled, Vector2(signf(velocity.x) * FLOOR_PROBE, 0.0)) < 1.0:
			velocity.x = 0.0
		else:
			velocity.y = maxf(velocity.y, 0.0)
	return travelled.limit_length(MAX_LEAD)


func _cast(space: PhysicsDirectSpaceState2D, from: Vector2, motion: Vector2) -> float:
	if motion.is_zero_approx():
		return 0.0
	_query.transform = Transform2D(0.0, from)
	_query.motion = motion
	var fractions := space.cast_motion(_query)
	return fractions[0] if fractions.size() == 2 else 0.0
