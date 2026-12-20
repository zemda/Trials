extends LevelRoute
## Level 4

const CP1_CELL := Vector2(148.5, -66.0)
const CP2_CELL := Vector2(162.5, -128.2)
const HP2_DROP_TICKS := 10
const MP_BOARD_RATIO := 0.54
const RAIL_RELEASE_X := 258.7
const ROPE14_RELEASE_DEG := 45.0
const EXIT_JUMP_X := 238.9


func _init() -> void:
	super("res://levels/level04/Level04.tscn")
	retry_limit = 8
	leg("lower climb", _lower_climb)
	leg("mid ascent", _mid_ascent, CP1_CELL, _recover_mid_ascent)
	leg("top crossing", _top_crossing, CP2_CELL)


func _lower_climb() -> bool:
	return await play_to_t1() and await play_from_t1() and await play_to_cp1()


func _mid_ascent() -> bool:
	return await play_cp1_to_t2() and await play_from_t2()


func _recover_mid_ascent() -> bool:
	if cell().y >= -120.0 or cell().x <= 230.0:
		return false
	hold(-1)
	await until(func() -> bool: return deaths > 0, 400)
	return deaths > 0


func _top_crossing() -> bool:
	return await play_top_crossing()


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


func hop_block(jump_x: float, target_x: float, row: float, min_x: float, max_x: float) -> bool:
	return await run_and_jump_at(jump_x, 1, 120) and await steer_to(target_x, row, min_x, max_x, 150)


func land_seesaw(plank: Node2D, max_row: float, max_frames := 150) -> bool:
	return await until(func() -> bool:
		var sx: float = plank.global_position.x / T
		steer(sx)
		return player().is_on_floor() and absf(cell().x - sx) < 3.5 and cell().y < max_row
	, max_frames)


func play_to_t1() -> bool:
	if not await until_landed(-5, 11.5, 15.5, 120):
		return fail("start: spawn ledge %s" % where())
	await stand_at(12.4)
	if not await hop_block(14.6, 19.5, -8, 17.5, 21.5) or not await hop_block(20.6, 27.0, -8, 25.5, 28.5):
		return fail("start: blocks %s" % where())
	if not await run_and_jump_at(27.6, 1, 120) or not await rope_hop(Vector2(33.7, -13.9), 55.0, 0, 25.0) \
			or not await rope_hop(Vector2(40.3, -16.1), 55.0, 2, 35.0, 400, NAN, func() -> bool: return all_of("Projectile").is_empty()):
		return fail("start: ropes 1-2 %s" % where())
	if not await steer_to(50.0, -12, 48.5, 51.5, 150):
		return fail("start: seesaw ledge %s" % where())
	await stand_at(49.2)
	var s1: Node2D = level.get_node("SeeSaws/Seesaw/Plank")
	var s2: Node2D = level.get_node("SeeSaws/Seesaw2/Plank")
	if not await run_and_jump_at(50.6, 1, 120) or not await land_seesaw(s1, -13.0) \
			or not await run_and_jump_at(57.8, 1, 90) or not await land_seesaw(s2, -16.0) \
			or not await run_and_jump_at(66.8, 1, 90):
		return fail("start: seesaws %s" % where())
	if not await until(func() -> bool:
		if cell().x < 20.0 or cell().x > 90.0: return true
		if player().is_on_floor() and cell().x >= 69.5: hold(1 if cell().x < 71.4 else -1)
		else: steer(71.4)
		return false
	, 180):
		return fail("start: enter T1 %s" % where())
	hold(0)
	return true


func play_from_t1(hp2_drop_ticks := HP2_DROP_TICKS) -> bool:
	if cell().x > 90.0:
		return await until_landed(-32, 97.5, 103.5, 240) or fail("t1 lucky: land %s" % where())
	if not await until_landed(-21, 5.5, 9.5, 240):
		return fail("t1 sad: ledge %s" % where())
	await stand_at(6.5)
	if not await run_and_jump_at(8.6, 1, 120) or not await until(func() -> bool:
		steer(14.2)
		return player().is_on_floor() and cell().x >= 12.8 and cell().x <= 15.2 and cell().y <= -23.5
	, 120):
		return fail("t1 sad: step %s" % where())
	hold(0)
	if cell().y > -24.5:
		await hop_to(14.5, 90)
	if not await run_and_jump_at(14.7, 1, 90) or not await rope_hop(Vector2(20.25, -30.25), 60.0, 1, 30.0):
		return fail("t1 sad: rope 3 %s" % where())
	if not await until(func() -> bool:
		steer(26.7)
		return player().is_on_floor() and cell().x >= 25.0 and cell().x <= 29.5 and cell().y <= -25.5
	, 120) or not await run_and_jump_at(28.5, 1, 60):
		return fail("t1 sad: destructible %s" % where())
	if not await swing_hook(Vector2(37, -35), func() -> bool: return cell().y <= -37.15) \
			or not await steer_to(37.5, -37, 36.5, 40.5, 120):
		return fail("t1 sad: hp1 %s" % where())
	await stand_at(37.4)
	if not await run_and_jump_at(39.8, 1, 90) or not await rope_hop(Vector2(46.8, -43.7), 55.0, 1, 30.0) \
			or not await steer_to(54.0, -41, 52.5, 55.5, 150) \
			or not await hop_block(54.6, 59.0, -41, 57.5, 60.5) \
			or not await hop_block(59.6, 63.0, -41, 61.5, 64.5):
		return fail("t1 sad: rope 4 & blocks %s" % where())
	await stand_at(62.6)
	if not await run_to(64.2, 1, 90):
		return fail("t1 sad: run off block c %s" % where())
	await wait(hp2_drop_ticks)
	if not await swing_hook(Vector2(74, -46), func() -> bool: return cell().x > 84.0 and cell().y < -42.0):
		return fail("t1 sad: hp2 %s" % where())
	hold(1)
	if not await until(func() -> bool: return cell().y > -31.0 or player().is_on_floor(), 180):
		return fail("t1 sad: fly to merge %s" % where())
	return await steer_to(100.0, -32, 97.5, 103.5, 120) or fail("t1 sad: merge %s" % where())


func play_to_cp1() -> bool:
	await stand_at(99.0)
	if not await run_and_jump_at(102.6, 1, 120) \
			or not await swing_hook(Vector2(113, -44), func() -> bool: return cell().x > 119.0 and cell().y < -45.0) \
			or not await swing_hook(Vector2(128, -58), func() -> bool: return cell().x > 133.0 and cell().y < -58.5):
		return fail("cp1: hp3-4 %s" % where())
	hold(1)
	await wait(4)
	if not await swing_hook(Vector2(146, -64), func() -> bool: return cell().y <= -68.5) \
			or not await steer_to(148.5, -65, 146.5, 150.5, 120):
		return fail("cp1: hp5 %s" % where())
	return await walk_to_the_checkpoint()


func play_cp1_to_t2(mp_board := MP_BOARD_RATIO) -> bool:
	await stand_at(147.6)
	var s3: Node2D = level.get_node("SeeSaws/Seesaw3/Plank")
	if not await run_and_jump_at(149.6, 1, 90) \
			or not await swing_hook(Vector2(161, -78), func() -> bool: return cell().x > 165.0 and cell().y < -68.5) \
			or not await land_seesaw(s3, -64.0):
		return fail("mid: hp6 & seesaw 3 %s" % where())
	var mp: PathFollow2D = level.get_node("Platforms/MovingPlatform/PathFollow2D")
	var settled := [0]
	if not await until(func() -> bool:
		var sx: float = s3.global_position.x / T
		hold(1 if cell().x < sx - 0.15 else (-1 if cell().x > sx + 0.15 else 0))
		settled[0] += 1
		return settled[0] >= 12 and mp.progress_ratio >= mp_board and mp.progress_ratio <= mp_board + 0.03
	, 600) or not await run_and_jump_at(173.0, 1, 60):
		return fail("mid: jump to moving platform %s" % where())
	if not await until(func() -> bool:
		var p := mp.global_position / T
		steer(p.x + 0.5)
		return player().is_on_floor() and absf(cell().x - (p.x + 0.5)) < 3.5 and absf(cell().y - p.y) < 2.5
	, 120):
		return fail("mid: land on moving platform %s" % where())
	var ride_done := await until(func() -> bool:
		var p := mp.global_position / T
		if mp.progress_ratio >= 0.16 and mp.progress_ratio <= 0.35: hold(1)
		else: hold(1 if cell().x < p.x + 0.3 else (-1 if cell().x > p.x + 0.7 else 0))
		return mp.progress_ratio >= 0.22 and mp.progress_ratio <= 0.35 and (cell().x >= p.x + 1.4 or mp.progress_ratio >= 0.25)
	, 400)
	if not ride_done:
		return fail("mid: ride moving platform %s" % where())
	hold(1)
	await jump()
	await wait(3)
	release("move_up")
	if not await rope_hop(Vector2(207.5, -73.1), 55.0, 2, 35.0, 400) \
			or not await rope_hop(Vector2(218.0, -71.4), 55.0, 1, 35.0, 300, 218.0) \
			or not await rope_hop(Vector2(230.9, -75.25), 90.0, 1, 20.0):
		return fail("mid: ropes 5-7 %s" % where())
	await until(func() -> bool: return player().velocity.y > 0.0 and cell().y > -72.5, 60)
	if not await swing_hook(Vector2(243, -79), func() -> bool: return cell().x > 249.5 and player().velocity.y < 0.0):
		return fail("mid: hp7 %s" % where())
	hold(1)
	if not await swing_hook(Vector2(259, -76), func() -> bool: return cell().x > 261.5 and cell().y < -70.0):
		return fail("mid: hp8 %s" % where())
	hold(1)
	await wait(2)
	if not await climb_hp9_chimney():
		return fail("mid: hp9 chimney %s" % where())
	await stand_at(279.0)
	if not await run_and_jump_at(283.5, 1, 120) \
			or not await rope_hop(Vector2(292.75, -93.6), 55.0, 2, 40.0, 400) \
			or not await rope_hop(Vector2(309.4, -88.25), 75.0, 1, 25.0, 400):
		return fail("mid: ropes 8-9 %s" % where())
	if not await until(func() -> bool:
		if cell().x < 250.0: return true
		steer(322.7)
		return false
	, 180):
		return fail("mid: enter T2 %s" % where())
	hold(0)
	return true


func climb_hp9_chimney() -> bool:
	await wait(12)
	var hp9_top := bite(hook_near(Vector2(278, -79))) + Vector2(0, -16.0)
	if not await hook_onto(hp9_top, 45):
		return false
	var reached := await until(func() -> bool:
		hold(1 if cell().y < hp9_top.y / T else -1)
		return cell().y <= -77.2 and cell().x > 276.5
	, 120)
	await let_go()
	if not reached:
		return false
	var wall_dir := 1
	for kick in 6:
		if cell().y <= -86.8:
			break
		hold(wall_dir)
		if not await until(func() -> bool: return player().is_on_wall() or cell().y <= -86.8, 45) or cell().y <= -86.8:
			break
		release("move_up")
		await step()
		await jump()
		wall_dir = -wall_dir
		hold(wall_dir)
		await wait(6)
	return await steer_to(280.5, -86, 277.5, 284.5, 120)


func play_from_t2(rail_release_x := RAIL_RELEASE_X, rope14_deg := ROPE14_RELEASE_DEG) -> bool:
	if cell().y < -100.0:
		return await until_landed(-127, 160.5, 164.5, 240) and await until_taken(60)
	return await play_bottom_rail_to_t3(rail_release_x, rope14_deg)


func play_bottom_rail_to_t3(rail_release_x := RAIL_RELEASE_X, rope14_deg := ROPE14_RELEASE_DEG) -> bool:
	if not await until_landed(-27, 212.5, 215.5, 240):
		return fail("t2 sad: pad %s" % where())
	var rail := level.get_node("Platforms/RailHook") as RailHook
	# camera is still panning after the teleport
	await until(func() -> bool: return screen_rect().get_center().distance_to(player().global_position) < 24.0, 120)
	await stop(5)
	if not await hook_onto(bite(rail.hook_point()), 45):
		return fail("t2 sad: hook rail (%s)" % failure)
	hold(0)
	var rode := await until(func() -> bool: return cell().x >= rail_release_x, 600)
	await let_go()
	if not rode or not await rope_hop(Vector2(262.3, -36.1), -1.0, 4, rope14_deg, 600):
		return fail("t2 sad: rail & rope 14 %s" % where())
	var r15 := rope_near(Vector2(276.6, -38.4))
	if not await grab_rope(r15, 150):
		return fail("t2 sad: grab rope 15 %s" % where())
	await climb(r15, r15.max_held_length(), 150)
	hold(0)
	if not await until(func() -> bool: return swing_angle(r15) > 15.0 and player().velocity.x >= 60.0 and player().velocity.x <= 200.0, 300):
		return fail("t2 sad: rope 15 release %s" % where())
	await jump_off_rope(1)
	if not await rope_hop(Vector2(284.4, -31.3), 70.0, 2, 35.0, 400, 284.4):
		return fail("t2 sad: rope 16 %s" % where())
	if not await until(func() -> bool:
		if cell().y < -100.0: return true
		steer(297.2)
		return false
	, 180):
		return fail("t2 sad: enter T3 %s" % where())
	hold(0)
	if cell().x < 200.0:
		return await until_landed(-127, 160.5, 164.5, 240) and await until_taken(60)
	await until_landed(-134, 236.0, 239.5, 240)
	return fail("t3 lucky skipped cp2 at %s" % where())


func play_top_crossing(exit_jump_x := EXIT_JUMP_X) -> bool:
	if not await until_landed(-127, 160.5, 164.5, 120):
		return fail("top: cp2 %s" % where())
	await stand_at(161.6)
	var s4: Node2D = level.get_node("SeeSaws/Seesaw4/Plank")
	var s5: Node2D = level.get_node("SeeSaws/Seesaw5/Plank")
	var s6: Node2D = level.get_node("SeeSaws/Seesaw6/Plank")
	if not await run_and_jump_at(163.5, 1, 90) or not await land_seesaw(s4, -127.0) \
			or not await run_and_jump_at(s4.global_position.x / T + 1.2, 1, 60) or not await land_seesaw(s5, -128.0) \
			or not await run_and_jump_at(s5.global_position.x / T + 1.2, 1, 60) or not await land_seesaw(s6, -127.5) \
			or not await run_and_jump_at(s6.global_position.x / T + 1.2, 1, 60) \
			or not await steer_to(202.0, -127, 198.5, 205.5, 150):
		return fail("top: seesaws %s" % where())
	await stand_at(201.0)
	if not await run_to(205.2, 1, 90) \
			or not await swing_hook(Vector2(217, -135), func() -> bool: return cell().x > 222.5 and cell().y < -136.0):
		return fail("top: hp10 %s" % where())
	hold(1)
	await wait(2)
	if not await swing_hook(Vector2(232, -147), func() -> bool: return cell().x > 234.5 and cell().y < -145.0):
		return fail("top: hp11 %s" % where())
	if not await steer_to(238.2, -134, 236.5, 240.5, 150):
		return next_checkpoint_taken() or fail("top: exit ledge %s" % where())
	await stand_at(237.4)
	if not await run_and_jump_at(exit_jump_x, 1, 90):
		return fail("top: jump to exit %s" % where())
	hold(1)
	return await until_taken(120)
