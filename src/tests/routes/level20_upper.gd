extends "res://tests/routes/level20_flank.gd"
## Rooms 8 to 10: the belfry, the bolt face and the crown

## takeoff x, landing x and row, the group solid on landing; a spring entry also holds the spring's x
const BELFRY: Array = [
	[14.5, Vector2(12.0, 160), 0], [12.8, Vector2(16.0, 156), 1], [15.7, Vector2(12.5, 152), 0], [12.8, Vector2(16.5, 148), -1],
	[19.5, Vector2(18.8, 143), 0, 21.5], [18.3, Vector2(16.0, 140), 1], [14.3, Vector2(12.0, 137), 0], [12.8, Vector2(16.5, 133), -1],
	[19.5, Vector2(18.8, 130), 0, 21.5], [18.3, Vector2(16.0, 126), 1],
]
const BELFRY_EXIT := Vector3(17.3, 19.0, 122)
const SPRING_CUE := 30
const FACE_WALL_STAND := 38.3
const FACE_LEAD := 30
const FACE_TOP_ROW := 112.3
const HALL_ROPES: Array[float] = [59.5, 48.5, 35.5, 26.5]
const SHAFT_WALL_STAND := 66.3
const SHAFT_TOP_ROW := 95.3
const SHAFT_LEAD := 26
const ROPE_RELEASE := 35.0
const SLOT_ROPE := Vector2(15.5, 62)
const SLOT_HOLD := 52.0
const CRYSTAL_DELAY := 8
const CROWN_TAKEOFF := 37.6
const BEAT_DELAY := 0


func phases() -> PhaseController:
	return all_of("PhaseController").front() as PhaseController


## stands at takeoff and jumps `delay` ticks into the warn flash before the swap that makes `group` solid
func beat_hop(takeoff: float, landing: Vector2, group: int, delay: int) -> bool:
	if not await stand_at(takeoff):
		return false
	var bell := phases()
	if not await until(func() -> bool: return bell.group != group and bell.ticks_to_swap() <= bell.warn_ticks - delay, 300):
		return fail("the bell never rang")
	if not await hop_to(landing.x):
		return fail("the beat hop never landed %s" % where())
	return landed_on(landing.y, landing.x - 2.5, landing.x + 2.5) or fail("missed the bell platform %s" % where())


## waits beside the spring until `cue` ticks before the swap that makes `group` solid and steps on it
func spring_hop(takeoff: float, spring_x: float, landing: Vector2, group: int, cue: int) -> bool:
	if not await stand_at(takeoff):
		return false
	var bell := phases()
	if not await until(func() -> bool: return bell.group != group and bell.ticks_to_swap() == cue, 300):
		return fail("the bell never rang")
	var thrown := func() -> bool:
		steer(spring_x, 0.0)
		return player().velocity.y < -300.0
	if not await until(thrown, 120):
		return fail("the spring never threw me %s" % where())
	var landed := func() -> bool:
		steer(landing.x)
		return player().velocity.y >= 0.0 and player().is_on_floor()
	await until(landed, 150)
	hold(0)
	return landed_on(landing.y, landing.x - 3.0, landing.x + 3.0) or fail("missed the platform over the spring %s" % where())


func play_belfry(delay := BEAT_DELAY, cue := SPRING_CUE) -> bool:
	for index in BELFRY.size():
		var hop: Array = BELFRY[index]
		var ok := false
		if hop.size() > 3:
			ok = await spring_hop(hop[0], hop[3], hop[1], hop[2], cue)
		elif hop[2] < 0:
			ok = await stand_at(hop[0]) and await hop_to(hop[1].x) and landed_on(hop[1].y, hop[1].x - 2.5, hop[1].x + 2.5) \
					or fail("missed the spring ledge %s" % where())
		else:
			ok = await beat_hop(hop[0], hop[1], hop[2], delay)
		if not ok:
			return false
	var bell := phases()
	if not await stand_at(BELFRY_EXIT.x) or not await until(func() -> bool: return bell.ticks_to_swap() <= bell.warn_ticks - delay, 300):
		return false
	return await hop_up(BELFRY_EXIT.y, BELFRY_EXIT.z) or fail("missed the floor over the belfry %s" % where())


## a ward_px of 0 never wards
func play_bolt_face(lead := FACE_LEAD, ward_px := WARD_RANGE) -> bool:
	if not await run_and_jump_at(22.2, 1):
		return false
	hold(1)
	if not await until_landed(122.0, 27.0) or not await stand_at(FACE_WALL_STAND):
		return fail("never reached the bolt face %s" % where())
	if not await climb_on_pegs(quiller_near(Vector2(26.5, 118)), FACE_WALL_STAND, FACE_TOP_ROW, lead):
		return false
	await jump()
	hold(1)
	if not await until_landed(108.0, 39.0):
		return fail("missed the ledge over the face")
	await stop()
	var hatch := nearest("SwitchBarrier", Vector2(47.5, 105)) as SwitchBarrier
	if hatch.is_open():
		return fail("the hatch opened before the ward")
	if not await hold_the_ledge(hatch, ward_px):
		return false
	return await stand_at(51.0) or fail("never got through the hatch %s" % where())


## turns the first bolt from the face's archer once it is ward_px away, and wards off the shaft archer's bolts
## from the right, until the hatch opens
func hold_the_ledge(hatch: SwitchBarrier, ward_px: float) -> bool:
	for i in 360:
		if hatch.is_open():
			return true
		if (ward_px > 0.0 and is_shot_heading(ward_px, 1)) or is_shot_heading(WARD_RANGE, -1):
			await ward()
		else:
			await step()
	return fail("the hatch stayed shut")


func is_shot_heading(range_px: float, heading: int) -> bool:
	var chest := player().global_position + CHEST
	return flying_shots().any(func(shot: Projectile) -> bool:
		var to_player := chest - shot.global_position
		return signf(shot.velocity.x) == heading and to_player.length() < range_px \
				and absf(to_player.cross(shot.velocity.normalized())) < MISS_DISTANCE and to_player.dot(shot.velocity) > 0.0)


func swing_angle(rope: Rope) -> float:
	var offset: Vector2 = Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


## swings `turns` times and jumps off heading `direction` as the swing passes release_deg
func pump_and_let_go(rope: Rope, turns: int, release_deg: float, direction := 1, max_frames := 900) -> bool:
	var turned := 0
	var last_sign := 0
	var previous := INF
	for i in max_frames:
		var moving := signi(roundi(player().velocity.x / 5.0))
		if moving != 0:
			if last_sign != 0 and moving != last_sign:
				turned += 1
			last_sign = moving
		hold(moving if moving != 0 else direction)
		var angle := swing_angle(rope) * direction
		var below := absf(angle) < 90.0 and absf(previous) < 90.0
		if turned >= turns and moving == direction and below and previous < release_deg and angle >= release_deg:
			await jump_off_rope(direction)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return false


func play_peg_shaft(lead := SHAFT_LEAD) -> bool:
	hold(1)
	if not await until_warding(func() -> bool: return cell().x > 50.5 and player().is_on_floor() and cell().y > 110.0, 240):
		return fail("never reached the peg shaft %s" % where())
	if not await run_and_jump_at(52.2, 1):
		return false
	hold(1)
	if not await until_landed(111.0, 57.0) or not await stand_at(SHAFT_WALL_STAND):
		return fail("never reached the peg shaft wall %s" % where())
	if not await climb_on_pegs(quiller_near(Vector2(56.5, 107)), SHAFT_WALL_STAND, SHAFT_TOP_ROW, lead):
		return false
	await jump()
	hold(1)
	return await until_landed(91.0, 67.0, 70.0) or fail("missed the ledge at the veil %s" % where())


func play_ropes(release_deg := ROPE_RELEASE, offset_rope := -1) -> bool:
	if not await stand_at(68.5) or not await run_and_jump_at(67.4, -1):
		return false
	for i in HALL_ROPES.size():
		var rope: Rope = nearest("Rope", Vector2(HALL_ROPES[i], 80.0))
		hold(-1)
		await until(func() -> bool: return cell().x < HALL_ROPES[i] + 1.5 or player().is_on_floor(), 120)
		if not await grab(rope):
			return fail("missed rope %d %s" % [i + 1, where()])
		if not await climb(rope, 96.0):
			return fail("could not slide down rope %d %s" % [i + 1, where()])
		var release_at := release_deg if offset_rope < 0 or offset_rope == i else ROPE_RELEASE
		if not await pump_and_let_go(rope, 1, release_at, -1):
			return fail("could not swing off rope %d %s" % [i + 1, where()])
	var slot: Rope = nearest("Rope", SLOT_ROPE)
	hold(-1)
	await until(func() -> bool: return cell().x < SLOT_ROPE.x + 1.5 or player().is_on_floor(), 120)
	if not await grab(slot):
		return fail("missed the rope under the roof %s" % where())
	if not await climb(slot, SLOT_HOLD, 600):
		return fail("could not climb out of the veil %s" % where())
	await jump_off_rope(1)
	release("jump_off_rope")
	return await until_landed(67.0, 17.0, 24.0, 120) or fail("missed the roof %s" % where())


func dash_through(x: int, y: int) -> void:
	await dash(x, y)
	await until(func() -> bool: return state() == &"DASH", 10)
	await until(func() -> bool: return state() != &"DASH", 30)
	release("move_up")


func play_crystal(delay := CRYSTAL_DELAY) -> bool:
	if not await stand_at(17.5):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await dash_through(1, -1)
	if not player().abilities.is_dash_charged():
		return fail("the crystal was missed")
	await wait(delay)
	await dash_through(0, -1)
	return await steer_to(25.5, 55.0, 23.5, 28.5) or fail("missed the ledge over the crystal %s" % where())


## jumps straight up until clear of the ledge at row, then steers onto it
func hop_up(target_x: float, row: float) -> bool:
	await jump()
	hold(0)
	await until(func() -> bool: return cell().y < row - 0.3 or player().velocity.y > 0.0, 60)
	release("move_up")
	return await steer_to(target_x, row, target_x - 2.0, target_x + 2.0)


func play_crown(takeoff := CROWN_TAKEOFF) -> bool:
	for step_up: Vector3 in [Vector3(27.0, 30.5, 52), Vector3(32.0, 35.5, 49)]:
		if not await stand_at(step_up.x) or not await hop_up(step_up.y, step_up.z) or not landed_on(step_up.z, step_up.y - 2.0, step_up.y + 2.0):
			return fail("missed the step at %s %s" % [step_up, where()])
	if not await run_and_jump_at(takeoff, 1):
		return false
	hold(1)
	await glide_until(func() -> bool: return cell().x > 39.0 and player().is_on_floor(), 300)
	hold(0)
	if not level.is_completed() and not landed_on(58.0, 63.0, 70.0):
		return fail("the glide fell short %s" % where())
	if not level.is_completed():
		hold(1 if cell().x < 66.5 else -1)
	return await until(func() -> bool: return level.is_completed(), 120) or fail("missed the exit %s" % where())
