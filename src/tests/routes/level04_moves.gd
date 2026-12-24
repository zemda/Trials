extends LevelRoute
## Level 4, running, rope and hook moves


func hook_near(near: Vector2) -> HookPoint:
	var best: HookPoint = null
	for node in all_of("HookPoint"):
		if not node is RailHook and (best == null or node.global_position.distance_to(near * T) < best.global_position.distance_to(near * T)):
			best = node as HookPoint
	return best


func rope_near(near: Vector2) -> Rope:
	return nearest("Rope", near) as Rope


func bite(point: HookPoint) -> Vector2:
	return point.get_node("CollisionShape2D").global_position + Vector2(0, 0.5).rotated(point.global_rotation)


func aim_in_view(target: Vector2) -> Vector2:
	var view := screen_rect().grow(-8.0)
	var from := grappling_hook().global_position
	var along := (target - from).normalized()
	var lo := 0.0
	var hi := 400.0
	for i in 14:
		var mid := (lo + hi) * 0.5
		if view.has_point(from + along * mid): lo = mid
		else: hi = mid
	return from + along * lo


func hook_onto(target: Vector2, frames := 45) -> bool:
	return await shoot(aim_in_view(target)) and await hooked_within(frames)


func swing_hook(at: Vector2, release_when: Callable, max_frames := 120) -> bool:
	if not await hook_onto(bite(hook_near(at)), 45):
		return false
	hold(0)
	var ok := await until(release_when, max_frames)
	await let_go()
	return ok


func swing_angle(rope: Rope) -> float:
	var offset: Vector2 = Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


func grab_rope(rope: Rope, max_frames := 150, steer_x := NAN) -> bool:
	for i in max_frames:
		if not is_nan(steer_x):
			steer(steer_x)
		if Rope.find_in_reach(player()) == rope and not player().is_attached_to_rope and i % 2 == 0:
			press("attach_rope")
		else:
			release("attach_rope")
		await step()
		release_jump_after_the_peak()
		if rope.is_held():
			release("attach_rope")
			release("move_up")
			return true
		if interrupted() or (i > 8 and player().is_on_floor()):
			break
	release("attach_rope")
	return false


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
		if interrupted() or not rope.is_held():
			return false
	return false


func rope_hop(at: Vector2, held: float, turns: int, release_deg: float, max_frames := 300, steer_x := NAN, clear := func() -> bool: return true) -> bool:
	var rope := rope_near(at)
	if not await grab_rope(rope, 150, steer_x):
		return false
	await climb(rope, rope.max_held_length() if held < 0.0 else held, 180)
	return await pump_and_let_go(rope, turns, release_deg, 1, max_frames, clear)


func hurt() -> bool:
	return player()._is_in_knockback


func bird_near(at: Vector2) -> Enemy:
	return nearest("Enemy", at) as Enemy


func since_shot(bird: Enemy) -> float:
	return bird.weapon._since_shot


func hop_at(x: float, direction: int) -> bool:
	hold(direction)
	if not await until(func() -> bool: return (cell().x - x) * direction >= -0.4, 300):
		return fail("never at %.1f %s" % [x, where()])
	await jump()
	return true


func run_off(x: float, direction: int) -> bool:
	hold(direction)
	return await until(func() -> bool: return (cell().x - x) * direction >= 0.3, 300) or fail("never off %s" % where())


func land(direction: int, row: float, min_x: float, max_x: float) -> bool:
	hold(direction)
	for i in 260:
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor() and not hurt():
			break
		if direction > 0 and cell().x > min_x + 1.5 or direction < 0 and cell().x < max_x - 1.5:
			steer(clampf(cell().x, min_x + 2.0, max_x - 2.0) if max_x - min_x > 8.0 else (min_x + max_x) / 2.0)
	hold(0)
	return landed_on(row, min_x, max_x) or fail("land %d..%d row %d %s" % [min_x, max_x, row, where()])


func jump_over(x: float, direction: int, row: float, min_x: float, max_x: float) -> bool:
	return await hop_at(x, direction) and await land(direction, row, min_x, max_x)


func drop_off(x: float, direction: int, target_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await run_off(x, direction):
		return false
	for i in 200:
		steer(target_x)
		await step()
		if interrupted():
			return false
		if player().is_on_floor():
			break
	hold(0)
	return landed_on(row, min_x, max_x) or fail("drop %s" % where())


## walks up steps: jumps whenever a wall stops it
func up_the_steps(direction: int, row: float, min_x: float, max_x: float) -> bool:
	for i in 300:
		hold(direction)
		if player().is_on_floor() and not hurt() and cell().y <= row + 0.2 and cell().x > min_x and cell().x < max_x:
			return landed_on(row, min_x, max_x)
		if player().is_on_floor() and player().is_on_wall():
			await jump()
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
	return fail("no way up %s" % where())


func take_rope(at: Vector2) -> bool:
	return await grab_rope(rope_near(at), 150) or fail("no grab %s" % where())


## like take_rope but brakes over the rope on the way
func catch_rope(at: Vector2) -> bool:
	return await grab_rope(rope_near(at), 150, at.x) or fail("no catch %s" % where())


func slide_down(at: Vector2) -> bool:
	var rope := rope_near(at)
	await climb(rope, rope.max_held_length(), 700)
	return rope.is_held() or fail("slid off %s" % where())


func climb_to(at: Vector2, held: float) -> bool:
	var rope := rope_near(at)
	await climb(rope, held, 700)
	return rope.is_held() or fail("climbed off %s" % where())


func swing_off(at: Vector2, turns: int, release_deg: float, direction: int) -> bool:
	return await pump_and_let_go(rope_near(at), turns, release_deg, direction) or fail("swing %s" % where())


## jumps toward the rope without braking, slides to its end, pumps and lets go
func rope_throw(at: Vector2, turns: int, release_deg: float, direction := 1) -> bool:
	var rope := rope_near(at)
	if not await take_rope(at):
		return false
	await climb(rope, rope.max_held_length(), 240)
	return await swing_off(at, turns, release_deg, direction)


## lets go while the rope pulls up at least this steeply, with `bird` only within `quiet` seconds after its shot
func fling(at: Vector2, turns: int, steep_deg: float, direction: int, bird := Vector2.INF, quiet := 0.0) -> bool:
	var rope := rope_near(at)
	if not rope.is_held():
		if not await take_rope(at):
			return false
		await climb(rope, rope.max_held_length() - 4.0, 240)
	var turned := 0
	var last := 0
	for i in 1200:
		var moving := signi(roundi(player().velocity.x / 5.0))
		if moving != 0:
			if last != 0 and moving != last:
				turned += 1
			last = moving
		hold(moving if moving != 0 else direction)
		var climbing := rad_to_deg(atan2(-player().velocity.y, player().velocity.x * direction))
		if turned >= turns and player().velocity.x * direction > 60.0 and climbing >= steep_deg and climbing < steep_deg + 25.0 \
				and (bird == Vector2.INF or since_shot(bird_near(bird)) < quiet):
			await jump_off_rope(direction)
			return true
		await step()
		if interrupted() or not rope.is_held():
			return fail("lost the rope %s" % where())
	return fail("never steep enough %s" % where())


## hangs still: leans against the swing until it is gone
func hang_still(at: Vector2) -> bool:
	var calm := 0
	for i in 900:
		var speed := player().velocity.x
		hold(-signi(roundi(speed)) if absf(speed) > 12.0 else 0)
		calm = calm + 1 if absf(speed) < 30.0 and absf(cell().x - at.x) < 0.8 else 0
		if calm > 6:
			hold(0)
			return true
		await step()
		if interrupted() or not player().is_attached_to_rope:
			return fail("lost the rope %s" % where())
	return fail("never still %s" % where())


func hook_when_in_line(at: Vector2, direction: int, row: float) -> bool:
	var target := bite(hook_near(at))
	var hooked := false
	for i in 150:
		var from := grappling_hook().global_position
		var line := PhysicsRayQueryParameters2D.create(from, target + (from - target).normalized() * 4.0, 1)
		if from.distance_to(target) < 31.0 * T - 6.0 and player().get_world_2d().direct_space_state.intersect_ray(line).is_empty() \
				and await hook_onto(target, 45):
			hooked = true
			break
		hold(direction)
		await step()
		if interrupted():
			return false
	if not hooked:
		return fail("no hook %s" % where())
	hold(0)
	var reeled := await until(func() -> bool: return cell().y <= row, 200)
	await let_go()
	hold(direction)
	return reeled or fail("never reeled up %s" % where())
