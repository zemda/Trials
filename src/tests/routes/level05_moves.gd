extends LevelRoute
## What the rooms of Level 5 ask over and over: rope swings, wall jumps and timing a jump past swinging balls.


func wisp_near(near: Vector2) -> Wisp:
	var best: Wisp = null
	for wisp: Wisp in all_of("Wisp"):
		if best == null or wisp.home.distance_to(near * T) < best.home.distance_to(near * T):
			best = wisp
	return best


func wisp_state(wisp: Wisp) -> StringName:
	return wisp.fsm.current_state.state_name if is_instance_valid(wisp) else &""


func spider_from(home: Vector2) -> Spider:
	var best: Spider = null
	for spider: Spider in all_of("Spider"):
		if best == null or spider.home.distance_to(home * T) < best.home.distance_to(home * T):
			best = spider
	return best


func blocks_left(cells: Array) -> int:
	var left := 0
	for block in get_tree().get_nodes_in_group("cracked_blocks"):
		if not block.is_queued_for_deletion() and Vector2i((block.global_position / T).floor()) in cells:
			left += 1
	return left


func block_cells(x0: int, x1: int, y0: int, y1: int) -> Array:
	var out := []
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			out.append(Vector2i(x, y))
	return out


func crusher_back(crusher: Crusher) -> float:
	return (crusher.body.global_position.y - crusher.pixel_size().y * 0.5) / T


func swing_angle(rope: Rope) -> float:
	var offset: Vector2 = Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


## pumps with the swing and jumps off moving `direction` past release_deg, after `turns` reversals
func pump_and_let_go(rope: Rope, turns: int, release_deg: float, direction := 1, max_frames := 900, clear := func() -> bool: return true) -> bool:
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
		if turned >= turns and moving == direction and below and previous < release_deg and angle >= release_deg and clear.call():
			await jump_off_rope(direction)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return false


## steer_to that also lets the jump go after its peak
func drift_to(target_x: float, row: float, min_x := -INF, max_x := INF, max_frames := 150) -> bool:
	for i in max_frames:
		steer(target_x)
		await step()
		release_jump_after_the_peak()
		if interrupted() or (i > 3 and player().is_on_floor()):
			break
	hold(0)
	release("move_up")
	return landed_on(row, min_x, max_x)


## runs, jumps at `edge` and flies on the same way until close to `to_x`
func leap(edge: float, to_x: float, dir := 1, frames := 120) -> void:
	await run_and_jump_at(edge, dir)
	for i in frames:
		if (cell().x - to_x) * dir > -2.2 or interrupted() or (i > 3 and player().is_on_floor()):
			break
		hold(dir)
		await step()
		release_jump_after_the_peak()


## wall jumps up a shaft, leaving it moving `out`
func climb_shaft(row: float, dir := 1, out := 0) -> bool:
	hold(dir)
	await jump()
	return await wall_climb(func() -> bool: return cell().y <= row and player().velocity.y < 60.0 and (out == 0 or player().velocity.x * out > 30.0))


func swinging_near() -> Array[Node]:
	return all_of("Pendulum").filter(func(ball: Node2D) -> bool: return ball.global_position.distance_to(player().global_position) < 700.0)


func touches(ball: Pendulum, ahead: int, at: Vector2, extra: float) -> bool:
	var centre := (ball.global_position + ball._point_at(ball.angle_at(ball._tick + ahead))) / T
	var reach := ball.ball_radius * 0.85 / T + extra
	var dx := maxf(absf(centre.x - at.x) - 0.44, 0.0)
	var dy := maxf(maxf(centre.y - at.y, at.y - 1.94 - centre.y), 0.0)
	return dx * dx + dy * dy < reach * reach


## whether running from here and jumping at `edge` gets to `to` without meeting a ball
func clear_run(edge: float, dir: int, to: Vector2, extra := 0.15) -> bool:
	var at := cell()
	var speed := player().velocity / T
	var up := false
	var done := 0
	var balls := swinging_near()
	for n in range(1, 240):
		if done > 0:
			done += 1
			if done > 16:
				return true
		else:
			speed.x = move_toward(speed.x, dir * 13.75, 2.1) if (to.x - at.x) * dir > 0.0 else 0.0
			at.x += speed.x / 60.0
			if not up and (at.x - edge) * dir >= 0.0:
				up = true
				speed.y = -23.1
			if up:
				speed.y += 61.25 / 60.0
				at.y += speed.y / 60.0
			if (up and speed.y > 0.0 and at.y >= to.y and absf(at.x - to.x) < 1.5) or (not up and speed.x == 0.0):
				at = to
				done = 1
		for ball: Pendulum in balls:
			if touches(ball, n, at, extra):
				return false
	return true


## whether a jump straight up from from_x, drifting toward `to` after `turn` ticks, meets no ball
func rise_clear(from_x: float, to: Vector2, turn: int, delay: int) -> bool:
	var balls := swinging_near()
	var at := cell()
	var drift := 0.0
	var up := -1
	var pause := delay
	var fall := 0.0
	var stay := 0
	for n in range(1, 200):
		if up < 0:
			drift = move_toward(drift, signf(from_x - at.x) * 13.75, 2.1)
			if absf(from_x - at.x) < 0.25:
				at.x = from_x
				drift = 0.0
				pause -= 1
				if pause < 0:
					up = 0
					fall = -23.1
			at.x += drift / 60.0
		elif stay == 0:
			up += 1
			fall += 61.25 / 60.0
			at.y += fall / 60.0
			if up > turn:
				drift += signf(to.x - at.x) * 18.75 / 60.0
				at.x += drift / 60.0
			if fall > 0.0 and at.y >= to.y:
				at.y = to.y
				stay = 1
		else:
			stay += 1
			if stay > 14:
				return true
		for ball: Pendulum in balls:
			if touches(ball, n, at, 0.15):
				return false
	return false


## waits for the balls, then leaps to `to`; `rise` >= 0 jumps from standing and steers after that many ticks
func hop_past(edge: float, dir: int, to: Vector2, min_x: float, max_x: float, rise := -1) -> bool:
	if interrupted():
		return false
	await until(func() -> bool: return clear_run(edge, dir, to), 900)
	if rise >= 0:
		hold(0)
		await jump()
		await wait(rise)
	else:
		await leap(edge, to.x, dir)
	return await drift_to(to.x, to.y, min_x, max_x)


func rise_past(from_x: float, to: Vector2, min_x: float, max_x: float, turn := 10) -> bool:
	if interrupted():
		return false
	await until(func() -> bool: return rise_clear(from_x, to, turn, 2) and rise_clear(from_x, to, turn, 9), 900)
	await stand_at(from_x)
	hold(0)
	await jump()
	await wait(turn)
	return await drift_to(to.x, to.y, min_x, max_x)
