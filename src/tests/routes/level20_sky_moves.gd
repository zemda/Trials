extends "res://tests/routes/level20_lower.gd"
## moves of the rooms over the old crown


func in_a_row(parts: Array[Callable]) -> bool:
	for part in parts:
		if not await part.call():
			return false
	return true


func grounded() -> bool:
	return player().is_on_floor()


## glides toward x until done
func glide_to(x: float, done: Callable, max_frames := 400) -> bool:
	for i in max_frames:
		if done.call():
			release("move_up")
			hold(0)
			return true
		press("move_up")
		glide_toward(x)
		await step()
		if interrupted():
			return false
	release("move_up")
	return fail("glide to %.1f %s" % [x, where()])


## holds the way that brings him to rest over x
func air_to(x: float) -> void:
	var want := clampf((x - cell().x) * 16.0 * 7.0, -220.0, 220.0)
	var off := want - player().velocity.x
	hold(0 if absf(off) < 18.0 else signi(roundi(off)))


func fall_at(x: float, done: Callable, max_frames := 160) -> bool:
	for i in max_frames:
		if done.call():
			hold(0)
			return true
		air_to(x)
		await step()
		if interrupted():
			return false
	return false


func dash_up(x := 0) -> void:
	await dash_through(x, -1)


func dash_side(x: int) -> void:
	release("move_up")
	hold(x)
	press("dash")
	await step()
	release("dash")


func swarm_near(cell_at: Vector2) -> MothSwarm:
	return nearest("MothSwarm", cell_at) as MothSwarm


## glides to the swarm from above, lets go, wards and is thrown off it
func step_on(swarm: MothSwarm, x: Callable, max_frames := 200) -> bool:
	for i in max_frames:
		var chest := player().global_position + Vector2(0.0, -14.0)
		var gap := swarm.global_position.distance_to(chest)
		if gap < 62.0 and player().velocity.y > 0.0 and chest.y < swarm.global_position.y - 12.0 and absf(chest.x - swarm.global_position.x) < 12.0:
			release("move_up")
			await ward()
			if not await until(func() -> bool: return player().velocity.y < -150.0, 16):
				return fail("the ward met no swarm %s" % where())
			return true
		press("move_up")
		glide_toward(x.call())
		await step()
		if interrupted():
			return false
	return fail("never met the swarm %s" % where())


func climb_between(row: float, left: float, right: float, side := 1, max_frames := 500) -> bool:
	hold(side)
	if grounded():
		await jump()
	for i in max_frames:
		if cell().y < row:
			release("move_up")
			return true
		if grounded():
			hold(side)
			await jump()
		if player().is_on_wall_only() and (cell().x < left if side < 0 else cell().x > right):
			side = -side
			release("move_up")
			await step()
			press("move_up")
			hold(side)
		await step()
		if interrupted():
			return false
	release("move_up")
	return fail("wall climb %s" % where())


func spring_slam(spring_x: float, from_x: float) -> bool:
	if not await stand_at(from_x):
		return false
	hold(signi(roundi(spring_x - from_x)))
	await jump()
	await until(func() -> bool: return absf(cell().x - spring_x) < 0.5, 30)
	hold(0)
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	await slam()
	return await until(func() -> bool: return player().velocity.y < -400.0, 60) or fail("the spring never threw me %s" % where())
