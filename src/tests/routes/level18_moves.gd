extends "res://tests/routes/level12_moves.gd"
## What Level 18 asks of the player: glides bent by the wells, dashes straight through their fields, slams down past them.


func state() -> StringName:
	return player().fsm.current_state.state_name


func fly_until(done: Callable, steer_to_x: Callable, max_frames := 400) -> bool:
	for i in max_frames:
		press("move_up")
		var dx: float = steer_to_x.call() - cell().x
		hold(0 if absf(dx) < 0.3 else (1 if dx > 0.0 else -1))
		if done.call():
			break
		await step()
		if interrupted():
			break
	release("move_up")
	hold(0)
	return done.call()


## the jump key stays up until the dash is over, or the jump the dash ends in would start
func dash_flat() -> void:
	release("move_up")
	await step()
	await dash(1)
	await until(func() -> bool: return state() == &"DASH", 10)
	await until(func() -> bool: return state() != &"DASH", 30)


func jump_off(edge: float, direction := 1) -> void:
	await run_to(edge, direction)
	await jump()
	hold(direction)
	await until(func() -> bool: return player().velocity.y > 0.0, 60)


func glide_to_floor(steer_to_x := 1e6) -> bool:
	return await fly_until(func() -> bool: return player().is_on_floor(), func() -> float: return steer_to_x) or fail("never landed")


func play_lee(edge: float) -> bool:
	await jump_off(edge)
	if not await glide_to_floor():
		return false
	return landed_on(25.0, 57.0, 73.0) or fail("lee: missed the ledge")


func play_slingshot(edge: float) -> bool:
	await jump_off(edge)
	if not await glide_to_floor():
		return false
	return landed_on(21.0, 90.0, 103.0) or fail("slingshot: missed the ledge")


func play_over_the_well(edge: float, delay: int) -> bool:
	if not await run_to(edge, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await wait(delay)
	await dash_flat()
	if not await until(func() -> bool: return player().is_on_floor(), 200):
		return fail("over the well: never landed")
	return landed_on(20.0, 118.0, 133.0) or fail("over the well: missed")


## jumps off the edge and glides down onto the ledge, steering for it
func play_glide(edge: float, row: float, min_x: float, max_x: float, direction := 1) -> bool:
	await jump_off(edge, direction)
	if not await glide_to_floor((min_x + max_x) / 2.0):
		return false
	return landed_on(row, min_x, max_x) or fail("missed the ledge")


func play_rail(start: float, rail_at: Vector2, release_x: float, drop_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await run_to(start, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	var rail := nearest("RailHook", rail_at) as RailHook
	if not await ride_the_rail(rail, start + 4.5, release_x, drop_x):
		return false
	return landed_on(row, min_x, max_x) or fail("rail: missed the ledge")



## waits on the edge for the shuttle to come round, hooks it, lets go at the far end and dashes for the ledge
func play_shuttle(edge: float, rail_at: Vector2, catch_x: float, release_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await stand_at(edge):
		return false
	var rail := nearest("RailHook", rail_at) as RailHook
	var last := [rail.carriage_position().x]
	var coming := func() -> bool:
		var x := rail.carriage_position().x
		var ok: bool = x > last[0] and x / T < catch_x
		last[0] = x
		return ok
	if not await until(coming, 1200):
		return fail("shuttle: never came round")
	await jump()
	hold(1)
	if not await glide_until(func() -> bool: return player().velocity.y > -30.0):
		return fail("shuttle: missed it")
	hold(0)
	if not await shoot(bite(rail)) or not await hooked_within(30):
		return fail("shuttle: not hooked")
	if not await until(func() -> bool: return cell().x > release_x, 600):
		return fail("shuttle: did not carry")
	await let_go()
	hold(1)
	await glide_until(func() -> bool: return player().velocity.y > 0.0, 60)
	await dash_flat()
	if not await glide_to_floor((min_x + max_x) / 2.0):
		return false
	return landed_on(row, min_x, max_x) or fail("shuttle: missed the ledge")

func play_crystals(edge: float, first_delay: int, second_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await run_to(edge, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await wait(first_delay)
	await dash_flat()
	var far := func() -> float: return 1e6
	if not await fly_until(func() -> bool: return cell().x > second_x or player().is_on_floor(), far):
		return fail("crystals: no crystal")
	if not player().abilities.is_dash_charged():
		return fail("crystals: the crystal was missed")
	await dash_flat()
	if not await fly_until(func() -> bool: return player().is_on_floor(), far):
		return fail("crystals: never landed")
	return landed_on(row, min_x, max_x) or fail("crystals: missed the ledge")



## waits on the edge until the saw is on its way up, then the crystal crossing
func play_saw_crossing(edge: float, saw_at: Vector2, low_row: float, second_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await stand_at(edge - 0.5):
		return false
	var saw := nearest("RailSaw", saw_at) as Node2D
	var last := [saw.blade_position().y]
	var rising := func() -> bool:
		var y: float = saw.blade_position().y
		var ok: bool = y < last[0] and y / T < low_row
		last[0] = y
		return ok
	if not await until(rising, 600):
		return fail("saw crossing: the saw never turned")
	return await play_crystals(edge, 0, second_x, row, min_x, max_x)

func play_lift_and_dash(edge: float, dash_x: float, row: float, min_x: float, max_x: float) -> bool:
	await jump_off(edge)
	var far := func() -> float: return 1e6
	if not await fly_until(func() -> bool: return cell().x > dash_x, far):
		return fail("lift and dash: never reached the dash")
	await dash_flat()
	if not await fly_until(func() -> bool: return player().is_on_floor(), func() -> float: return (min_x + max_x) / 2.0):
		return fail("lift and dash: never landed")
	return landed_on(row, min_x, max_x) or fail("lift and dash: missed the ledge")



## lifted up the far side of the well, a dash up clears its top and the glide comes back over it
func play_around(edge: float, turn_x: float, turn_row: float, row: float, min_x: float, max_x: float) -> bool:
	await jump_off(edge)
	var far := func() -> float: return 1e6
	if not await fly_until(func() -> bool: return cell().x > turn_x and cell().y < turn_row, far):
		return fail("around: never rose beside the well")
	release("move_up")
	await step()
	await dash(0, -1)
	await until(func() -> bool: return state() == &"DASH", 10)
	await until(func() -> bool: return state() != &"DASH", 30)
	if not await fly_until(func() -> bool: return player().is_on_floor(), func() -> float: return (min_x + max_x) / 2.0):
		return fail("around: never landed")
	return landed_on(row, min_x, max_x) or fail("around: missed the ledge")


func play_glide_to_exit(edge: float, direction: int) -> bool:
	await jump_off(edge, direction)
	await fly_until(func() -> bool: return level.is_completed() or player().is_on_floor(), func() -> float: return 1e6 * direction)
	return level.is_completed() or await run_on_to_the_checkpoint(direction)
