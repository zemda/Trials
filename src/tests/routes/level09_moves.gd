extends DashRoute
## Level 9, the moves of the new rooms: each room counts in cells of its own, x the way the player goes through it

var room_origin := Vector2.ZERO
var room_flipped := false


func cells_of(world: Vector2) -> Vector2:
	var at := super(world) - room_origin
	return Vector2(-at.x, at.y) if room_flipped else at


func world_of(at: Vector2) -> Vector2:
	return super(room_origin + (Vector2(-at.x, at.y) if room_flipped else at))


func press(action: StringName) -> void:
	super(_mirrored(action))


func release(action: StringName) -> void:
	super(_mirrored(action))


func vel() -> Vector2:
	var velocity := player().velocity
	return Vector2(-velocity.x, velocity.y) if room_flipped else velocity


## walks in from the room before and plays this one
func in_room(origin: Vector2, flipped: bool, from_x: float, play_room: Callable) -> bool:
	room_origin = origin
	room_flipped = flipped
	if cell().x < from_x:
		await run_to(from_x, 1, 400)
	var done: bool = await play_room.call()
	room_origin = Vector2.ZERO
	room_flipped = false
	return done


func stand_at(cell_x: float, max_frames := 600) -> bool:
	for attempt_index in 6:
		if absf(cell().x - cell_x) < 0.15 and player().is_on_floor() and absf(vel().x) < 1.0:
			return true
		var direction := 1 if cell_x > cell().x else -1
		var arrived := func() -> bool:
			return (cell().x + vel().x * absf(vel().x) / (2.0 * player().movement_data.friction) / T - cell_x) * direction >= -0.05
		hold(direction)
		if not await until(arrived, max_frames):
			return false
		await stop()
		await until(func() -> bool: return player().is_on_floor() and absf(vel().x) < 1.0, 60)
	return absf(cell().x - cell_x) < 0.3


func steer(target_x: float, slack := 2.0) -> void:
	var dx := (target_x - cell().x) * T
	var braking := vel().x * absf(vel().x) / (2.0 * player().movement_data.air_acceleration)
	hold(1 if dx - braking > slack else (-1 if dx - braking < -slack else 0))


## wall to wall until done
func kick_up(done: Callable, side := 1, limit := 600) -> bool:
	press("move_up")
	hold(side)
	for i in limit:
		if done.call():
			return true
		if interrupted():
			return false
		if player().is_on_wall_only():
			side = signi(roundi(player().get_wall_normal().x)) * (-1 if room_flipped else 1)
			hold(0)
			await between_ticks()
			press("move_up")
			hold(side)
			await wait(2)
		else:
			await step()
	return fail("climb")


func charged(frames := 60) -> bool:
	return await until(is_dash_ready, frames)


func slab(x: float, y: float) -> Crusher:
	return nearest("Crusher", Vector2(x, y)) as Crusher


func slab_in(crusher: Crusher, state: int, frames := 600) -> bool:
	return await until(func() -> bool: return crusher.state == state, frames)


func up_over(dir: int, row: float, from := -40.0) -> bool:
	hold(0)
	await jump()
	await apex(from)
	await dash(Vector2i(0, -1))
	hold(dir)
	return await until_landed(row, -INF, INF, 120)


## steers to x until done
func drift(x: float, done: Callable, frames := 240) -> bool:
	for i in frames:
		if done.call():
			return true
		steer(x)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
	return fail("drift %.1f" % x)


func below(row: float) -> Callable:
	return func() -> bool: return cell().y >= row


## a dash through a crystal: fires, keeps the key, waits for the charge
func through(dir: Vector2i, held: int, frames := 50) -> bool:
	await dash(dir)
	hold(held)
	return await charged(frames)


## a dash that is cut short by the next one: back as soon as the crystal is taken
func snap(dir: Vector2i, held: int, frames := 40) -> bool:
	hold(dir.x)
	if dir.y < 0:
		press("move_up")
	else:
		release("move_up")
	if dir.y > 0:
		press("move_down")
	else:
		release("move_down")
	press("dash")
	await step()
	release("dash")
	await until(is_dashing, 6)
	var ok := await until(is_dash_ready, frames)
	release("move_down")
	hold(held)
	return ok


func car(rail: RailHook) -> Vector2:
	return cells_of(rail.hook_point().global_position)


func catch(rail: RailHook) -> bool:
	if not await shoot(await led_strap(rail)):
		return fail("aim, carriage %s" % car(rail))
	return await hooked_within(40) or fail("hook, carriage %s" % car(rail))


## rides until the carriage is where done says, then lets go
func ride(rail: RailHook, done: Callable, frames := 900) -> bool:
	if not await until(done, frames):
		return fail("ride, carriage %s" % car(rail))
	await let_go()
	return true


func _mirrored(action: StringName) -> StringName:
	if not room_flipped:
		return action
	if action == &"move_left":
		return &"move_right"
	if action == &"move_right":
		return &"move_left"
	return action
