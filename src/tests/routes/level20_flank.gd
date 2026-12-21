extends "res://tests/routes/level20_pegs.gd"
## Rooms 6 and 7: the updraft flank and the gantry

const SETTLE_TICKS := 120
const BOB_DELAY := 52
const ENTRY_DELAY := 112
const HIGH_BOB_DELAY := 44
## rail cell, saw cell, release x, direction of travel, then the landing: row, from x, to x
const GANTRY: Array = [
	[Vector2(34, 196), Vector2(27, 188), 21.0, -1, Vector3(194, 10, 21)],
	[Vector2(13, 186), Vector2(20, 178), 26.0, 1, Vector3(184, 26, 44)],
	[Vector2(38, 176), Vector2(34, 171), 25.0, -1, Vector3(174, 10, 25)],
]
const LOOP_RAIL := Vector2(27, 164)
const GANTRY_DELAY := 48


func play_headwind(delay := 0) -> bool:
	var gust := nearest("WindZone", Vector2(55.0, 199.0)) as WindZone
	if not await stand_at(52.5):
		return false
	await until(func() -> bool: return blowing(gust), 400)
	await until(func() -> bool: return not blowing(gust), 400)
	if not await until(blowing.bind(gust), 400):
		return fail("the headwind never came")
	await wait(delay)
	if not await run_to(53.0, 1):
		return false
	await jump()
	hold(1)
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	var out := func() -> bool:
		if cell().y < 201.0:
			hold(-1)
		else:
			steer(56.5)
		return player().is_on_floor()
	await glide_until(out, 400)
	hold(0)
	return landed_on(202.0, 30.0, 51.0) or fail("the headwind kept me off the ledge")


func play_drafts(entry_delay := ENTRY_DELAY) -> bool:
	return await stand_at(39.5) and await play_draft(40.5, Vector3(45.0, 245.5, 247), Vector2(51.0, 61.0), 1, BOB_DELAY) \
			and await play_draft_past_bob(59.5, Vector3(55.5, 230.5, 232), Vector2(37.0, 46.9), -1, entry_delay) \
			and await stand_at(37.5) and await play_draft(38.0, Vector3(41.5, 215.5, 217), Vector2(51.0, 61.0), 1, HIGH_BOB_DELAY)


func pendulum_near(cell_at: Vector2) -> Pendulum:
	return nearest("Pendulum", cell_at) as Pendulum


func blowing(zone: WindZone) -> bool:
	return absf(zone.signed_envelope(Engine.get_physics_frames())) > 0.01


## stands at stand_x until the bob below the draft's top has swung past heading `direction`, then rides it
func play_draft_past_bob(stand_x: float, column: Vector3, landing: Vector2, direction: int, delay: int) -> bool:
	if not await stand_at(stand_x):
		return false
	var bob := pendulum_near(Vector2(column.x, column.z + 9.0))
	var last := [bob.ball_position().x - bob.global_position.x, false]
	var crossed := func() -> bool:
		var offset := bob.ball_position().x - bob.global_position.x
		last[1] = last[1] or (signf(offset) == direction and signf(last[0]) != direction)
		last[0] = offset
		return last[1]
	if not await until(crossed, 400):
		return fail("the bob never came by")
	await wait(delay)
	return await play_draft(stand_x + direction * 0.5, column, landing, direction, BOB_DELAY)


## glides up the draft over column.x to column.y, hovers there until the bob swings past its pivot heading away
## from `direction` and `delay` ticks more, then drifts across onto the landing at row column.z
func play_draft(edge: float, column: Vector3, landing: Vector2, direction: int, delay: int) -> bool:
	if not await run_to(edge, direction):
		return false
	await jump()
	hold(direction)
	await until(func() -> bool: return player().velocity.y > 0.0 or absf(cell().x - column.x) < 1.5, 60)
	var pendulum := pendulum_near(Vector2(column.x, column.y))
	var last := pendulum.ball_position().x - pendulum.global_position.x
	var go_at := -1
	var hovered := 0
	for i in 900:
		press("move_up")
		var offset := pendulum.ball_position().x - pendulum.global_position.x
		if cell().y < column.y:
			hovered += 1
		if go_at < 0 and hovered > SETTLE_TICKS and signf(offset) == -direction and signf(last) != -direction:
			go_at = i + delay
		last = offset
		if go_at >= 0 and i >= go_at:
			hold(direction)
		else:
			steer(column.x)
		await step()
		if interrupted() or (go_at >= 0 and player().is_on_floor()):
			break
	release("move_up")
	hold(0)
	return landed_on(column.z, landing.x, landing.y) or fail("the draft missed the ledge")


func saw_near(cell_at: Vector2) -> RailSaw:
	return nearest("RailSaw", cell_at) as RailSaw


## waits until the saw turns at the end of its track heading `heading` (-1 up, 1 down)
func saw_turns(saw: RailSaw, heading: int, max_frames := 600) -> bool:
	var last := [saw.blade_position().y, 0.0]
	var turned := func() -> bool:
		var y := saw.blade_position().y
		var motion := signf(y - last[0])
		var ok: bool = motion == heading and last[1] == -heading
		if motion != 0.0:
			last[1] = motion
		last[0] = y
		return ok
	return await until(turned, max_frames) or fail("the saw never turned")


func ride_carriage(rail: RailHook, direction: int, release_x: float, landing: Vector3) -> bool:
	if not await shoot(bite(rail)) or not await hooked_within(30):
		return fail("the carriage was not hooked")
	if not await until(func() -> bool: return (cell().x - release_x) * direction > 0.0, 600):
		return fail("the carriage did not carry %s" % where())
	await let_go()
	hold(direction)
	await until(func() -> bool: return player().is_on_floor(), 120)
	hold(0)
	return landed_on(landing.x, landing.y, landing.z) or fail("missed the gantry ledge")


func play_gantry_rail(index: int, delay := GANTRY_DELAY, release_shift := 0.0) -> bool:
	var stage: Array = GANTRY[index]
	var rail := nearest("RailHook", stage[0]) as RailHook
	if not await stand_at(stage[0].x + 0.5):
		return false
	if not await saw_turns(saw_near(stage[1]), -1):
		return false
	await wait(delay)
	return await ride_carriage(rail, stage[3], stage[2] + release_shift * stage[3], stage[4])


func play_loop_rail(lead := 0) -> bool:
	var rail := nearest("RailHook", LOOP_RAIL) as RailHook
	if not await stand_at(21.5):
		return false
	var low := func() -> bool:
		var at := rail.carriage_position() / T
		return at.y > LOOP_RAIL.y and at.x < LOOP_RAIL.x + 0.6 + lead * 0.1
	if not await until(low, 900):
		return fail("the loop never came round")
	if not await shoot(bite(rail)) or not await hooked_within(30):
		return fail("the loop was not hooked")
	var top := func() -> bool:
		var at := rail.carriage_position() / T
		return at.y < LOOP_RAIL.y - 5.0 and at.x < 28.5
	if not await until(top, 600):
		return fail("the loop did not carry %s" % where())
	await let_go()
	hold(-1)
	await until(func() -> bool: return player().is_on_floor(), 120)
	hold(0)
	return landed_on(164.0, 10.0, 26.0) or fail("missed the gantry top")


## release_shift moves where the second carriage is let go, in cells along its run
func play_gantry(release_shift := 0.0) -> bool:
	for index in GANTRY.size():
		if not await play_gantry_rail(index, GANTRY_DELAY, release_shift if index == 1 else 0.0):
			return false
	return await play_loop_rail()
