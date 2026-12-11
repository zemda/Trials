class_name JumpTrajectory
extends RefCounted
## The flight model shared by the planner, the follower and the debug drawing.
##
## It reproduces what Enemy does every physics tick, measured in the engine:
##   1. if the body was not on the floor after the previous move, velocity += gravity * dt
##   2. move_and_slide() moves it by velocity * dt
## A jump therefore gets no gravity on its first tick (the body still stood on the
## floor), and a walk-off drop gets gravity from the first tick after it left the
## floor. A circle walking off a ledge rolls over the corner: it stays on the floor,
## dipping slightly, until the contact normal is steeper than floor_max_angle or
## the dip per tick exceeds the floor snap length. Positions are offsets of the
## node origin from the launch point, in pixels, one per tick ([0] is the launch).
##
## While rolling, the engine's depenetration (recovery) pushes the body out along
## the corner normal at the start of every tick, before the move and the floor
## snap. That nudges it a little further over the edge each tick and lifts it
## before the snap test, so it is part of the model (see _recovery_push).

## Upper bound on simulated ticks (10 s at 60 Hz); longer flights are not planned.
const MAX_TICKS := 600
## Godot's tolerance when comparing a contact normal with floor_max_angle.
const FLOOR_ANGLE_THRESHOLD := 0.01
## Share of the margin penetration removed by four recovery passes of 40 %.
const RECOVERY_FRACTION := 1.0 - 0.6 * 0.6 * 0.6 * 0.6
## The snap still catches a floor this share of the safe margin beyond its
## length. Measured: 1.041 px below caught, 1.071 px missed (margin 0.08).
const SNAP_REACH_MARGIN := 0.7
## Floor decisions closer than this to their limit are marked borderline.
const BORDERLINE_PX := 0.02
const BORDERLINE_ANGLE := 0.005

var launch_velocity := Vector2.ZERO
var positions := PackedVector2Array()
## First tick on which the body is in the air (1 for a jump), -1 if it never left.
var leave_tick := -1
## Tick on which the body touches down, or -1 when the simulation did not land.
var landing_tick := -1
## A walk-off whose floor contact was decided too close to the engine's limits
## (snap reach, floor angle) to trust either outcome; the planner avoids these.
var borderline := false


func duration(profile: MovementProfile) -> float:
	return float(maxi(landing_tick, positions.size() - 1)) * profile.delta_time()


## Simulates a body standing on a floor and launched with launch_velocity.
## launch_velocity.y < 0 is a jump; 0 walks off a ledge whose edge lies
## ledge_distance pixels ahead in the direction of launch_velocity.x.
## With landing_drop given, the simulation stops on the tick the descending body
## reaches that height (pixels below the launch floor; negative is higher) and
## the last position is clamped onto that floor, as move_and_slide does.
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
	var gap := 0.0 # between the circle and the ledge corner after the last tick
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
						# The snap casts down from where recovery left the body.
						var fall := dip - position.y + lift
						var reach := profile.floor_snap_length + SNAP_REACH_MARGIN * profile.safe_margin
						if absf(angle - angle_limit) < BORDERLINE_ANGLE \
								or (angle <= angle_limit and absf(fall - reach) < BORDERLINE_PX):
							flight.borderline = true
						if angle > angle_limit or fall > reach:
							keeps_floor = false
						elif dip - position.y > profile.safe_margin:
							# Snapped onto the corner (a snap shorter than the margin is skipped).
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


## How far the engine's recovery pushes a circle out of a corner it rests on, gap
## pixels away. Godot recovers contacts closer than the safe margin, moving
## 40 % of (depth - 5 % of the margin) per pass, four passes. The floor snap
## stops up to 1/256 of its length short of contact; half of that on average.
static func _recovery_push(profile: MovementProfile, gap: float) -> float:
	var resting_gap := maxf(gap, profile.floor_snap_length / 512.0)
	var depth := profile.safe_margin * 0.95 - resting_gap
	return maxf(depth, 0.0) * RECOVERY_FRACTION


## Finds the launch that lands the body offset pixels from the launch point
## (offset.y is the height difference of the two floors, positive downwards).
## launch_speed is the upward launch speed; 0 means walking off a ledge that is
## ledge_distance pixels ahead. Returns null when no horizontal speed up to the
## run speed lands there.
static func solve(profile: MovementProfile, offset: Vector2, launch_speed: float,
		ledge_distance: float) -> JumpTrajectory:
	if is_zero_approx(offset.x):
		return null
	var dt := profile.delta_time()
	var direction := signf(offset.x)

	if launch_speed > 0.0:
		# Vertical motion does not depend on the horizontal speed, so the landing
		# tick is fixed and the horizontal speed follows from it.
		var vertical := simulate(profile, Vector2(0.0, -launch_speed), 0.0, MAX_TICKS, offset.y)
		if vertical.landing_tick <= 0:
			return null
		var speed := absf(offset.x) / (vertical.landing_tick * dt)
		if speed > profile.run_speed + 0.001:
			return null
		var flight := simulate(profile, Vector2(direction * speed, -launch_speed), 0.0,
				vertical.landing_tick + 1, offset.y)
		return flight if flight.landing_tick == vertical.landing_tick else null

	# Walking off: the time spent on the ledge depends on the speed. The body
	# covers roughly `lead` pixels before it leaves the floor and the rest during
	# the fall, which gives an estimate of the landing tick; the ticks around it
	# are checked exactly (ledge part simulated, free fall solved in closed form
	# with the same integration rule) and the fastest consistent one wins.
	# Borderline walk-offs are skipped: the engine may decide them either way.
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


## Ticks a body that just left the floor (zero vertical speed, gravity from the
## next tick on) needs to fall height pixels.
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
