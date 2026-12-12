class_name JumpTrajectory
extends RefCounted

## Upper bound on simulated ticks (10 s at 60 Hz); longer flights are not planned.
const MAX_TICKS := 600
## Godot's tolerance when comparing a contact normal with floor_max_angle.
const FLOOR_ANGLE_THRESHOLD := 0.01
## Share of the margin penetration removed by four recovery passes of 40 %.
const RECOVERY_FRACTION := 1.0 - 0.6 * 0.6 * 0.6 * 0.6
## The floor snap catches a floor this share of the margin beyond its length (measured: 1.041 px caught, 1.071 px missed).
const SNAP_REACH_MARGIN := 0.7
const BORDERLINE_PX := 0.02
const BORDERLINE_ANGLE := 0.005

var launch_velocity := Vector2.ZERO
var positions := PackedVector2Array()
var leave_tick := -1
var landing_tick := -1
var borderline := false


func duration(profile: MovementProfile) -> float:
	return float(maxi(landing_tick, positions.size() - 1)) * profile.delta_time()


static func simulate(profile: MovementProfile, velocity: Vector2, ledge_distance: float,
		max_ticks: int = MAX_TICKS, landing_drop: float = NAN) -> JumpTrajectory:
	var flight := JumpTrajectory.new()
	flight.launch_velocity = velocity
	var dt := profile.delta_time()
	var gravity_step := profile.gravity * dt
	var direction := signf(velocity.x)
	var radius := profile.radius()
	var check_landing := not is_nan(landing_drop)

	var position := Vector2.ZERO
	var on_floor := true
	var gap := 0.0
	flight.positions.append(position)

	for tick in range(1, max_ticks + 1):
		if not on_floor:
			velocity.y += gravity_step
		var previous := position
		var lift := 0.0
		if on_floor and velocity.y >= 0.0 and profile.shape == MovementProfile.Shape.CIRCLE:
			var over := position.x * direction - ledge_distance
			if over > 0.0:
				var push := _recovery_push(profile, gap)
				position.x += direction * push * over / radius
				lift = push * sqrt(1.0 - (over / radius) * (over / radius))
		position += velocity * dt

		if on_floor:
			if velocity.y < 0.0:
				on_floor = false
				flight.leave_tick = tick
			else:
				var past_edge := position.x * direction - ledge_distance
				var keeps_floor := true
				if profile.shape == MovementProfile.Shape.BOX:
					keeps_floor = past_edge < profile.body_size.x * 0.5
				elif past_edge > 0.0:
					if past_edge >= radius:
						keeps_floor = false
					else:
						var dip := radius - sqrt(radius * radius - past_edge * past_edge)
						var angle_limit := profile.floor_max_angle + FLOOR_ANGLE_THRESHOLD
						var angle := asin(past_edge / radius)
						var fall := dip - position.y + lift
						var reach := profile.floor_snap_length + SNAP_REACH_MARGIN * profile.safe_margin
						if absf(angle - angle_limit) < BORDERLINE_ANGLE \
								or (angle <= angle_limit and absf(fall - reach) < BORDERLINE_PX):
							flight.borderline = true
						if angle > angle_limit or fall > reach:
							keeps_floor = false
						elif dip - position.y > profile.safe_margin:
							position.y = dip
							gap = 0.0
						else:
							gap = dip - position.y
				if not keeps_floor:
					on_floor = false
					flight.leave_tick = tick

		if check_landing and not on_floor and position.y >= landing_drop and position.y > previous.y \
				and previous.y < landing_drop:
			position.y = landing_drop
			flight.positions.append(position)
			flight.landing_tick = tick
			return flight

		flight.positions.append(position)
	return flight


## How far the engine's recovery (four passes at 40 %) pushes a circle out of a corner it rests on.
static func _recovery_push(profile: MovementProfile, gap: float) -> float:
	var resting_gap := maxf(gap, profile.floor_snap_length / 512.0)
	var depth := profile.safe_margin * 0.95 - resting_gap
	return maxf(depth, 0.0) * RECOVERY_FRACTION


static func solve(profile: MovementProfile, offset: Vector2, launch_speed: float,
		ledge_distance: float) -> JumpTrajectory:
	if is_zero_approx(offset.x):
		return null
	var dt := profile.delta_time()
	var direction := signf(offset.x)

	if launch_speed > 0.0:
		var vertical := simulate(profile, Vector2(0.0, -launch_speed), 0.0, MAX_TICKS, offset.y)
		if vertical.landing_tick <= 0:
			return null
		var speed := absf(offset.x) / (vertical.landing_tick * dt)
		if speed > profile.run_speed + 0.001:
			return null
		var flight := simulate(profile, Vector2(direction * speed, -launch_speed), 0.0,
				vertical.landing_tick + 1, offset.y)
		return flight if flight.landing_tick == vertical.landing_tick else null

	if offset.y <= 0.0 or absf(offset.x) <= ledge_distance:
		return null
	var distance := absf(offset.x)
	var lead := ledge_distance + (profile.radius() * sin(profile.floor_max_angle)
			if profile.shape == MovementProfile.Shape.CIRCLE else profile.body_size.x * 0.5)
	var leave_reach := ledge_distance + profile.body_size.x * 0.5 + 1.0
	var span := distance - lead
	if span <= 0.0:
		return null
	var estimate := roundi(distance * fall_ticks(profile, offset.y) / span)
	var first := maxi(maxi(1, estimate - 4), ceili(distance / (profile.run_speed * dt) - 0.0001))
	for ticks in range(first, mini(estimate + 5, MAX_TICKS)):
		var speed := distance / (ticks * dt)
		var walk := simulate(profile, Vector2(direction * speed, 0.0), ledge_distance,
				ceili(leave_reach / (speed * dt)) + 2)
		if walk.leave_tick < 0 or walk.borderline:
			continue
		var leave_y := walk.positions[mini(walk.leave_tick, walk.positions.size() - 1)].y
		if walk.leave_tick + fall_ticks(profile, offset.y - leave_y) == ticks:
			var flight := simulate(profile, Vector2(direction * speed, 0.0), ledge_distance,
					ticks + 1, offset.y)
			return flight if flight.landing_tick == ticks else null
	return null


static func fall_ticks(profile: MovementProfile, height: float) -> int:
	if height <= 0.0:
		return 1
	var step := profile.gravity * profile.delta_time() * profile.delta_time()
	var ticks := maxi(1, ceili((-1.0 + sqrt(1.0 + 8.0 * height / step)) * 0.5))
	while ticks > 1 and step * (ticks - 1) * ticks * 0.5 >= height:
		ticks -= 1
	while step * ticks * (ticks + 1) * 0.5 < height:
		ticks += 1
	return ticks
