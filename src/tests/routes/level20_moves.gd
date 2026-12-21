extends "res://tests/routes/level18_hazards.gd"
## What Level 20 asks of the player: lantern relays, cog rides, the sealed pocket and the climb above the tide.


func light(lantern: Lantern, lift := 0.0) -> bool:
	if not await shoot(lantern.light_position() - Vector2(0.0, lift)):
		return false
	var lit := await until(func() -> bool: return lantern.is_lit(), 90)
	await let_go()
	return lit or fail("the hook missed the lantern at %s" % (lantern.global_position / T).snapped(Vector2(0.1, 0.1)))


func lantern_at(cell_at: Vector2) -> Lantern:
	return nearest("Lantern", cell_at) as Lantern


## each hop is x to take off from, x to steer for and the row it lands on
func hop_boards(hops: Array) -> bool:
	for hop: Vector3 in hops:
		var direction := 1 if hop.y > hop.x else -1
		if not await run_to(hop.x, direction):
			return false
		if not await hop_to(hop.y) or not landed_on(hop.z, hop.y - 2.6, hop.y + 2.6):
			return fail("missed the board at %s" % hop)
	return true


## lights the lantern, waits `lead` ticks less than it can, and hops the boards it holds
func relay(lantern_cell: Vector2, hops: Array, lead := 0) -> bool:
	if not await light(lantern_at(lantern_cell)):
		return false
	await wait(lead)
	return await hop_boards(hops)


func platform_angle(cog: Cog) -> float:
	var best := 0
	for index in cog.platforms:
		var spot := cog.global_position + cog.platform_position(index)
		if spot.distance_to(player().global_position) < (cog.global_position + cog.platform_position(best)).distance_to(player().global_position):
			best = index
	return wrapf(rad_to_deg(cog.platform_position(best).angle()), -180.0, 180.0)


## waits until any platform of the cog is within half a tick of `degrees`
func wait_for_platform(cog: Cog, degrees: float, max_frames := 900) -> bool:
	var half_step := absf(cog.deg_per_s) / Engine.physics_ticks_per_second / 2.0 + 0.01
	var near := func() -> bool:
		for index in cog.platforms:
			if absf(wrapf(rad_to_deg(cog.platform_position(index).angle()) - degrees, -180.0, 180.0)) <= half_step:
				return true
		return false
	return await until(near, max_frames) or fail("the cog never brought a platform to %.0f" % degrees)


## rides the platform under the player until it reaches `degrees`
func ride_to(cog: Cog, degrees: float, max_frames := 900) -> bool:
	hold(0)
	var half_step := absf(cog.deg_per_s) / Engine.physics_ticks_per_second / 2.0 + 0.01
	var there := func() -> bool: return absf(wrapf(platform_angle(cog) - degrees, -180.0, 180.0)) <= half_step
	return await until(there, max_frames) or fail("rode off the cog %s" % where())


## jumps and steers for the cog platform nearest the player until standing again
func leap_to(cog: Cog, direction: int, max_frames := 150, jumping := true) -> bool:
	hold(direction)
	if jumping:
		await jump()
	else:
		await until(func() -> bool: return not player().is_on_floor(), 60)
	for i in max_frames:
		var best := Vector2.INF
		for index in cog.platforms:
			var spot := cog.global_position + cog.platform_position(index)
			if spot.distance_to(player().global_position) < best.distance_to(player().global_position):
				best = spot
		steer(best.x / T, 1.0)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			hold(0)
			return true
	return fail("the leap to the cog missed %s" % where())


func on_cog(cog: Cog) -> bool:
	return player().is_on_floor() and player().global_position.distance_to(cog.global_position) < cog.radius + 24.0


func crusher_at(cell_at: Vector2) -> Crusher:
	return nearest("Crusher", cell_at) as Crusher


func returning(crusher: Crusher) -> Callable:
	return func() -> bool: return crusher.state == Crusher.State.RETURN


func vent_at(cell_at: Vector2) -> Vent:
	return nearest("Vent", cell_at) as Vent


## waits until the vent's beat enters `stage` and then `delay` more ticks
func sync_to(vent: Vent, stage: int, delay := 0) -> bool:
	await until(func() -> bool: return vent.stage() != stage, 400)
	if not await until(func() -> bool: return vent.stage() == stage, 400):
		return fail("the vent never reached its beat")
	await wait(delay)
	return deaths == 0


## a glider brakes hard, so a dead zone is enough
func glide_toward(target_x: float) -> void:
	var vx := player().velocity.x
	var dx := target_x - (cell().x + vx * absf(vx) / 16000.0)
	hold(1 if dx > 0.4 else (-1 if dx < -0.4 else 0))


## jumps into the column on the vent's hiss, glides up it and across to the landing once above turn_row
func ride_vent(vent: Vent, direction: int, delay: int, turn_row: float, landing: Vector3) -> bool:
	if not await sync_to(vent, Vent.Stage.WARN, delay):
		return false
	await jump()
	hold(direction)
	await until(func() -> bool: return player().velocity.y > 0.0 or absf(cell().x - vent.global_position.x / T) < 0.5, 60)
	var turned := false
	for i in 400:
		press("move_up")
		turned = turned or cell().y < turn_row
		if turned:
			glide_toward(landing.y)
		else:
			steer(vent.global_position.x / T)
		await step()
		if interrupted() or (i > 10 and player().is_on_floor()):
			break
	release("move_up")
	await stop()
	return landed_on(landing.z, landing.x, landing.y + 3.0) or fail("the vent missed the ledge")
