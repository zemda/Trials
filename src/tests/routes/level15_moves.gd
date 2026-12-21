extends LevelRoute
## What Level 15 asks over and over: the recall, crushers on a beat and hops onto turning cogs.


const ROPE_SYNC := 90


func recall() -> void:
	press(AbilityInputs.RECALL)
	await step()
	release(AbilityInputs.RECALL)


func recalled() -> bool:
	var blink := func() -> bool: return player().fsm.current_state.state_name == &"RECALL"
	if not await until(blink, 6):
		return fail("the recall did not start")
	return await until(func() -> bool: return not blink.call(), 30)


## runs to the plate, waits `dwell` ticks, snaps back and runs on to `past_x`
func play_vault(plate_x: float, past_x: float, dwell := 0, lag := 0) -> bool:
	if not await run_to(plate_x, signi(roundi(plate_x - cell().x))):
		return false
	await wait(dwell)
	await recall()
	if not await recalled():
		return false
	await wait(lag)
	return await run_to(past_x, 1)


func lifting(crusher: Crusher) -> bool:
	return crusher.state == Crusher.State.RETURN and crusher.travel < crusher.max_travel - 36.0


func clear_of(crusher: Crusher, margin := 85) -> bool:
	if lifting(crusher):
		return true
	var total := crusher.period_ticks()
	var at := (crusher.tick_count() + roundi(crusher.phase * total)) % total
	var until_warn := (total - crusher.warn_ticks() - at + total) % total
	return crusher.state == Crusher.State.IDLE and until_warn >= margin


func after_lift(crusher: Crusher, delay := 0, stay_near := 0.0) -> bool:
	for i in 400:
		if lifting(crusher) and (stay_near == 0.0 or absf(cell().x - stay_near) < 1.0):
			break
		if stay_near > 0.0:
			steer(stay_near)
		await step()
		if interrupted():
			return false
	hold(0)
	await wait(delay)
	return lifting(crusher) or fail("the crusher at %.0f lifts" % (crusher.global_position.x / T))


## stops at wait_x until the crusher lifts, then runs under it to beyond_x
func pass_under(crusher: Crusher, wait_x: float, beyond_x: float, delay := 0) -> bool:
	var direction := signi(roundi(beyond_x - wait_x))
	if not await run_to(wait_x, direction):
		return false
	await stop()
	if not await until(lifting.bind(crusher), 400):
		return fail("the crusher at %.0f lifts (%d)" % [crusher.global_position.x / T, crusher.state])
	await wait(delay)
	return await run_to(beyond_x, direction)


## waits until the cog's first platform or spoke is within half a tick of `degrees`
func wait_for_angle(cog: Cog, degrees: float, max_frames := 900) -> bool:
	var half_step := absf(cog.deg_per_s) / Engine.physics_ticks_per_second / 2.0
	return await until(func() -> bool: return absf(wrapf(rad_to_deg(cog.angle()) - degrees, -180.0, 180.0)) <= half_step, max_frames) \
			or fail("the cog never came round to %.0f" % degrees)


## jumps off and steers toward the platform of `cog` (the landing's middle when null) nearest to the player until standing again inside min_x..max_x
func leap(cog: Cog, min_x: float, max_x: float, dash_at_the_peak := false, gliding := false, dash_delay := 0) -> bool:
	var since_peak := -1
	if dash_at_the_peak:
		await until(func() -> bool: return player().abilities.is_dash_charged(), 120)
	hold(1)
	await jump()
	for i in 240:
		if gliding and cell().x < min_x - 0.5:
			hold(1)
		else:
			steer(_aim(cog, min_x, max_x))
		if dash_at_the_peak and since_peak < 0 and player().velocity.y > -10.0:
			since_peak = 0
		if since_peak >= 0:
			if since_peak == dash_delay:
				dash_at_the_peak = false
				press("dash")
			since_peak += 1
		await step()
		release("dash")
		if not gliding:
			release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			break
	hold(0)
	release("move_up")
	return (cell().x >= min_x and cell().x <= max_x) or fail("the leap missed")


## jumps off the floor onto a platform of the cog and stays riding it
func board(cog: Cog) -> bool:
	var floor_y := player().global_position.y
	hold(1)
	await jump()
	for i in 120:
		steer(_aim(cog, 0.0, 0.0))
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			break
	hold(0)
	return player().global_position.y < floor_y - 16.0 or fail("the platform was missed")


## the x to steer for: the platform nearest the player, or the middle of the landing when there is no cog
func _aim(cog: Cog, min_x: float, max_x: float) -> float:
	if cog == null:
		return (min_x + max_x) / 2.0
	if not cog.ferris:
		return cog.global_position.x / T
	var best := Vector2.INF
	for index in cog.platforms:
		var spot := cog.global_position + cog.platform_position(index)
		if spot.distance_to(player().global_position) < best.distance_to(player().global_position):
			best = spot
	return best.x / T


func run_on_to_the_exit() -> bool:
	hold(1)
	return await until(func() -> bool: return level.is_completed(), 300)


func wheel_spot(cog: Cog, index: int) -> Vector2:
	return (cog.global_position + cog.platform_position(index)) / T


## the platform of the cog the player rides or is nearest to
func carrier(cog: Cog) -> int:
	var best := 0
	for index in cog.platforms:
		if wheel_spot(cog, index).distance_to(player().global_position / T) < wheel_spot(cog, best).distance_to(player().global_position / T):
			best = index
	return best


## waits until a platform of the cog is inside the box (cells, relative to the cog's centre)
func wait_for_spot(cog: Cog, box: Rect2, max_frames := 900) -> bool:
	var inside := func() -> bool:
		for index in cog.platforms:
			if box.has_point(wheel_spot(cog, index) - cog.global_position / T):
				return true
		return false
	return await until(inside, max_frames) or fail("no platform ever came to %s, cog at %s, platform %s" % [box, cog.global_position / T, wheel_spot(cog, 0)])


## waits while riding until the carrying platform is inside the box
func ride_until(cog: Cog, box: Rect2, max_frames := 900) -> bool:
	var inside := func() -> bool:
		return box.has_point(wheel_spot(cog, carrier(cog)) - cog.global_position / T)
	return await until(inside, max_frames) or fail("the ride never came to %s" % box)


func slam_down() -> void:
	press("slam")
	await step()
	release("slam")


## stands on the trapdoor's middle, leaps and slams through it into the chamber below
func slam_through(cell_x: float, clapper: Pendulum = null) -> bool:
	if not await stand_at(cell_x):
		return fail("stand over the trapdoor at %.1f" % cell_x)
	var top := player().global_position.y
	await jump()
	await until(func() -> bool: return player().velocity.y >= 0.0, 60)
	await slam_down()
	var landed := func() -> bool: return player().is_on_floor() and player().global_position.y > top + 80.0
	return await until(landed, 240) or fail("the slam did not break through at %.1f" % cell_x)


## waits for the clapper's ball to hang out at the landing's side, `delay` ticks after it gets there
func wait_for_clapper(clapper: Pendulum, side: int, delay := 0) -> bool:
	var out := func() -> bool: return (clapper.ball_position().x - clapper.global_position.x) * side > 65.0
	await until(func() -> bool: return not out.call(), 240)
	if not await until(out, 240):
		return fail("the clapper never swung to the %d side" % side)
	await wait(delay)
	return true


## the bell floors: above each trapdoor, wait for the chamber's clapper, then slam through
func play_bell_floors(delay := 65) -> bool:
	var origin := 216.0
	if not await run_to(origin + 1.5, 1) or not await until(func() -> bool: return player().is_on_floor() and cell().y > 30.0, 120):
		return fail("drop onto the first floor")
	for i in 5:
		var left := i % 2 == 0
		var trap_x := origin + (4.5 if left else 16.5)
		var clapper: Pendulum = nearest("Pendulum", Vector2(origin + (6.5 if left else 14.5), 38.0 + 9.0 * i))
		if not await stand_at(trap_x) or not await wait_for_clapper(clapper, 1 if left else -1, delay):
			return false
		if not await slam_through(trap_x, clapper):
			return false
		if i == 4:
			return await run_to(origin + 27.0, 1)
		if not await run_to(origin + (16.5 if left else 4.5), 1 if left else -1):
			return false
	return true


func swing_angle(rope: Rope) -> float:
	var offset := Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


## pumps from the rope's end and lets go moving forward once the swing passes release_deg and `ready` is true
func swing_off(rope: Rope, release_deg: float, pace := Callable(), turns := 2) -> bool:
	if not await climb(rope, rope.max_held_length()):
		return fail("climbing to the end of the rope")
	if pace.is_valid():
		await pace.call()
	var counted := 0
	var last_way := 0
	var previous := INF
	for i in 900:
		var way := signi(roundi(player().velocity.x / 5.0))
		if way != 0:
			counted += 1 if last_way != 0 and way != last_way else 0
			last_way = way
		hold(way if way != 0 else 1)
		var angle := swing_angle(rope)
		if counted >= turns and way == 1 and previous < release_deg and angle >= release_deg:
			await jump_off_rope(1)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return fail("the swing never reached %.0f degrees" % release_deg)


func play_ropes(releases: Array, shift := 0.0, gated := true) -> bool:
	var ropes := all_of("Rope")
	ropes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	var first: Rope = ropes[0]
	if not await run_to(first.global_position.x / T - 3.0, 1):
		return false
	hold(1)
	await jump()
	if not await grab(first):
		return fail("missed the first rope")
	for i in ropes.size():
		var rope: Rope = ropes[i]
		var release: Vector2 = releases[i]
		var crusher := _crusher_after(rope)
		var pace := Callable()
		if gated and crusher != null:
			pace = sync_to_slam.bind(crusher, ROPE_SYNC + roundi(shift) * 15)
		if not await swing_off(rope, release.x, pace):
			return false
		if release.y >= 0.0:
			await wait(roundi(release.y))
			press("dash")
			await step()
			release("dash")
		if i + 1 < ropes.size():
			await until(func() -> bool: return not rope.is_in_reach(player()), 60)
			if not await grab(ropes[i + 1]):
				return fail("missed rope %d" % (i + 2))
	var landed := await until(func() -> bool: return player().is_on_floor() or deaths > 0, 200)
	return landed


func sync_to_slam(crusher: Crusher, delay: int) -> void:
	await until(func() -> bool: return crusher.state != Crusher.State.SLAM, 200)
	await until(func() -> bool: return crusher.state == Crusher.State.SLAM, 400)
	await wait(maxi(delay, 0))


func _crusher_after(rope: Rope) -> Crusher:
	var nearest_crusher: Crusher = null
	for crusher: Crusher in all_of("Crusher"):
		var gap := absf(crusher.global_position.x - rope.global_position.x)
		if gap < 9.0 * T and (nearest_crusher == null or gap < absf(nearest_crusher.global_position.x - rope.global_position.x)):
			nearest_crusher = crusher
	return nearest_crusher


func play_islands(delay: int, glide_ticks := 0) -> bool:
	var hops := [[Vector2(332, 51), 320.5, 325.2, 338.0, 343.9], [Vector2(349, 51), 339.0, 342.2, 354.0, 359.9], [Vector2(365, 51), 355.0, 358.2, 370.0, 375.9], [Vector2(382, 51), 371.0, 374.2, 389.0, 391.8], [Vector2(401, 51), 390.0, 391.2, 412.0, 423.9]]
	for i in hops.size():
		var hop: Array = hops[i]
		var pendulum: Pendulum = nearest("Pendulum", hop[0])
		var last := [0.0]
		var swung_in := func() -> bool:
			var offset := pendulum.ball_position().x - pendulum.global_position.x
			var crossed: bool = last[0] >= 130.0 and offset < 130.0
			last[0] = offset
			return crossed
		if not await stand_at(hop[1]) or not await until(swung_in, 400):
			return fail("the clapper never swings out")
		await wait(delay)
		if not await run_to(hop[2], 1):
			return false
		var gliding := i == hops.size() - 1
		if not await leap(null, hop[3], hop[4], true, gliding, glide_ticks if gliding else 0):
			return false
		hold(0)
	return true


func play_striking_hour(hall_delays: Array[int] = [0, 0, 0], bay_delay := 0, dwell := 0, lag := 0) -> bool:
	var xs: Array[float] = [432.0, 451.0, 470.0]
	for i in xs.size():
		var first: Crusher = nearest("Crusher", Vector2(xs[i] + 1.0, 75))
		var second: Crusher = nearest("Crusher", Vector2(xs[i] + 8.0, 75))
		if not await pass_under(first, xs[i] - 2.5, xs[i] + 4.5, hall_delays[i]):
			return fail("hall pair %d" % i)
		if not await run_to(xs[i] + 11.0, 1):
			return fail("hall floor %d" % i)
	if not await run_to(485.5, 1):
		return fail("the pit before the bay")
	var pair: Crusher = nearest("Crusher", Vector2(483, 85))
	if not await pass_under(pair, 486.0, 480.0, bay_delay):
		return fail("bay pair")
	return await play_vault(458.5, 489.0, dwell, lag) or fail("the gate closed first")


func wait_for_saw_top(saw: RailSaw, max_frames := 900) -> bool:
	var top := saw.global_position.y + 2.0
	await until(func() -> bool: return saw.blade_position().y > top + 24.0, max_frames)
	return await until(func() -> bool: return saw.blade_position().y <= top, max_frames) or fail("the saw never reached the top")


## launches from `launch_x` once the saw at (saw_x, saw_row) is at the top, `delay` ticks later, and glides to the landing
func nave_glide(launch_x: float, saw: RailSaw, delay: int, landing_min: float, landing_max: float) -> bool:
	return await stand_at(launch_x) \
			and await wait_for_saw_top(saw) \
			and await _delayed_leap(delay, landing_min, landing_max)


func _delayed_leap(delay: int, landing_min: float, landing_max: float) -> bool:
	await wait(delay)
	return await leap(null, landing_min, landing_max, false, true)
