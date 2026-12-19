class_name ShotPlanner
extends RefCounted

const ARC_STEPS: Array[float] = [2.0, 5.0, 10.0, 24.0, 48.0, 96.0]
const ARRIVE_DISTANCE: float = 12.0
const MAX_TICKS: int = 80


static func arcs(base: float, fixed: bool) -> Array[float]:
	var result: Array[float] = [base]
	if fixed:
		return result
	for i in range(ARC_STEPS.size() - 1, -1, -1):
		if ARC_STEPS[i] < base:
			result.append(ARC_STEPS[i])
	for step in ARC_STEPS:
		if step > base:
			result.append(step)
	return result


## positions after each tick of the projectile's own steps, the last is the contact point if it hits the world
static func path(space: PhysicsDirectSpaceState2D, shape: Shape2D, mask: int, from: Vector2, velocity: Vector2, ticks: int, gravity: float, tick: float, frame0: int = -1, exclude: Array[RID] = []) -> PackedVector2Array:
	var points := PackedVector2Array()
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape_rid = shape.get_rid()
	query.collision_mask = mask
	query.exclude = exclude
	var position := from
	if frame0 < 0:
		frame0 = Engine.get_physics_frames()
	for i in ticks:
		velocity = Projectile.step_velocity(velocity, position, gravity, tick, frame0 + i)
		var motion := velocity * tick
		query.transform = Transform2D(0.0, position)
		query.motion = motion
		var fractions := space.cast_motion(query)
		if fractions.size() == 2 and fractions[0] < 1.0:
			points.append(position + motion * fractions[1])
			return points
		position += motion
		points.append(position)
	return points


static func arrives(points: PackedVector2Array, target: Vector2) -> bool:
	return not points.is_empty() and points[points.size() - 1].distance_to(target) <= ARRIVE_DISTANCE
