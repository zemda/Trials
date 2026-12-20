extends LevelRoute
## What Level 12 asks of the player over and over: dash, glide and slam, the wall, the updraft and the rail.


func dash(x: int, y := 0) -> void:
	hold(x)
	if y < 0:
		press("move_up")
	elif y > 0:
		press("move_down")
	press("dash")
	await step()
	release("dash")
	release("move_down")


## holds jump through the fall; `until` would let it go again after the peak
func glide_until(done: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		press("move_up")
		if done.call():
			break
		await step()
		if interrupted():
			break
	release("move_up")
	return done.call()


func slam() -> void:
	press("slam")
	await step()
	release("slam")


func bite(rail: RailHook) -> Vector2:
	return rail.hook_point().get_node("CollisionShape2D").global_position + Vector2(0, 2.5)


## jump off `edge` and dash at the peak through the wind
func play_wall(edge: float, delay: int) -> bool:
	if not await run_to(edge, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await wait(delay)
	await dash(1)
	return await until(func() -> bool: return player().is_on_floor(), 200) or fail("the wind took the jump")


## jump into the column, hover at `centre` and turn for the ledge when `turn_row` is passed
func play_updraft(edge: float, centre: float, turn_row: float, ledge_row: float, ledge_x: float) -> bool:
	if not await run_to(edge, 1):
		return false
	await jump()
	hold(1)
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	for i in 300:
		if cell().x > ledge_x + 1.5:
			release("move_up")
			hold(0)
		else:
			press("move_up")
			if cell().y < turn_row:
				hold(1)
			else:
				steer(centre)
		await step()
		if interrupted() or (i > 10 and player().is_on_floor()):
			break
	release("move_up")
	return landed_on(ledge_row, ledge_x) or fail("the updraft missed the ledge")


## off the step and down on the spring, up to the top of the launch
func play_spring_launch(step_x: float, ledge_row: float, edge: float, spring_x: float) -> bool:
	if not await run_and_jump_at(step_x, 1):
		return false
	if not await until(func() -> bool: return player().is_on_floor() and cell().y < ledge_row, 60):
		return fail("missed the ledge")
	await run_to(edge, 1)
	await until(func() -> bool: return cell().x > spring_x and player().velocity.y > 40.0, 60)
	hold(0)
	await slam()
	return await until(func() -> bool: return player().velocity.y > -20.0, 200) or fail("the spring did not launch")


## from the air: glide up to the rail, hook it from a standstill, ride it, let go at release_x and stop gliding at drop_x
func ride_the_rail(rail: RailHook, near_x: float, release_x: float, drop_x: float) -> bool:
	hold(1)
	if not await glide_until(func() -> bool: return cell().x > near_x and player().velocity.y > -30.0):
		return fail("missed the rail")
	hold(0)
	await glide_until(func() -> bool: return absf(player().velocity.x) < 10.0, 60)
	if not await shoot(bite(rail)):
		return false
	if not await hooked_within(30):
		return fail("the rail was not hooked")
	if not await until(func() -> bool: return cell().x > release_x, 240):
		return fail("the rail did not carry")
	await let_go()
	hold(1)
	await glide_until(func() -> bool: return cell().x > drop_x)
	return await until(func() -> bool: return player().is_on_floor(), 120) or fail("missed the landing")
