extends LevelRoute
## Level 1


func _init() -> void:
	super("res://levels/level01/Level01.tscn")
	leg("climb", _climb)
	leg("pits", _pits, Vector2(105.5, -55))
	leg("last pit", _last_pit, Vector2(147.5, -60))


func _climb() -> bool:
	return await play_ground() and await play_first_rope() and await play_spider_blocks() and await play_planks() and await play_spring() and await play_second_rope() and await play_third_rope()


func _pits() -> bool:
	if not await hop_cut(105.5, 113.55, 115.5):
		return fail("pits: stairs")
	await stop(10)
	hold(-1)
	await until(func() -> bool: return cell().x < 115.4, 60)
	if not await steer_hop(112.5):
		return fail("pits: left hop")
	await stop(20)
	hold(1)
	await until(func() -> bool: return cell().x > 112.3, 60)
	if not await steer_hop(114.5):
		return fail("pits: hop to the low tile")
	await stop(20)
	hold(1)
	await until(func() -> bool: return cell().x > 114.6, 60)
	if not await fly(30, 11):
		return fail("pits: over the anchor")
	if not await fly(999, 6):
		return fail("pits: to the chain tip")
	await wait(6)
	if not await fly(999, -1):
		return fail("pits: to the raised block")
	return await run_to(147.5, 1, 120)


func fly(right_frames: int, cut: int, max_frames := 160) -> bool:
	hold(1)
	await jump()
	for i in max_frames:
		hold(1 if i < right_frames else 0)
		if i == cut or (i > 0 and player().velocity.y > 0.0):
			release("move_up")
		await step()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			return true
	return false


func steer_hop(target_x: float) -> bool:
	await jump()
	for i in 90:
		steer_by(target_x)
		await step()
		if player().velocity.y > 0.0:
			release("move_up")
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			hold(0)
			return true
	return false


func _last_pit() -> bool:
	if not await hop_cut(147.5, 149.6, 159.0):
		return fail("last pit: seesaw")
	if not await steer_hop(168.5):
		return fail("last pit: floating tile")
	await stop(10)
	hold(1)
	await until(func() -> bool: return cell().x > 168.8, 30)
	if not await steer_hop(177.5):
		return fail("last pit: slope")
	hold(1)
	var up := func() -> bool:
		if player().is_on_floor() and player().is_on_wall():
			press("move_up")
		return cell().x > 179.3 and player().is_on_floor()
	await until(up, 90)
	await stop(4)
	hold(1)
	await jump()
	var rope: Rope = nearest("Rope", Vector2(179.5, -70))
	if not await grab(rope):
		return fail("last pit: rope4 grab")
	if not await pump_and_let_go(rope, 3, 40.0, -1, 1200):
		return fail("last pit: rope4 release")
	if not await until_landed(-69.0, 171.0, 174.5):
		return fail("last pit: stair landing %s" % where())
	hold(-1)
	var walk := func() -> bool:
		if player().is_on_floor() and (player().is_on_wall() or cell().x < 162.8):
			press("move_up")
		if cell().x < 162.2 and player().velocity.y < -330.0:
			release("move_up")
		return cell().x < 158.0 and cell().y < -72.5
	if not await until(walk, 600):
		return fail("last pit: stairs %s" % where())
	return true


func hop_cut(from_x: float, jump_x: float, target_x: float, cut := -1, max_frames := 160) -> bool:
	var direction := 1 if target_x > jump_x else -1
	if absf(cell().x - from_x) > 0.15:
		hold(1 if from_x > cell().x else -1)
		await until(func() -> bool: return absf(cell().x - from_x) < 0.15, 90)
		await stop(4)
	await run_to(jump_x, direction, 90)
	await jump()
	for i in max_frames:
		if i == cut:
			release("move_up")
		steer_by(target_x)
		await step()
		if player().velocity.y > 0.0:
			release("move_up")
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			hold(0)
			return true
	return false


func steer_by(target_x: float) -> void:
	var dx := (target_x - cell().x) * 16.0
	var vx := player().velocity.x
	var braking := vx * absf(vx) / 600.0
	hold(1 if dx - braking > 2.0 else (-1 if dx - braking < -2.0 else 0))


func play_ground() -> bool:
	if not await run_and_jump_at(10.2, 1) or not await until_landed(-4, 11.0, 16.9, 90):
		return fail("ground: first step")
	if not await run_and_jump_at(16.2, 1) or not await until_landed(-5, 17.0, 22.9, 90):
		return fail("ground: second step")
	if not await run_and_jump_at(22.3, 1) or not await until_landed(-5, 27.0, 34.9, 120):
		return fail("ground: first spike pit")
	if not await hop_cut(28.0, 29.0, 30.3) or not landed_on(-7, 30.0, 31.0):
		return fail("ground: low block")
	if not await hop_cut(30.3, 30.8, 33.8) or not landed_on(-10, 33.0, 34.9):
		return fail("ground: high block")
	return true


func play_first_rope() -> bool:
	if not await run_and_jump_at(34.6, 1, 60):
		return fail("rope: jump")
	var rope: Rope = nearest("Rope", Vector2(39, -16))
	if not await grab(rope):
		return fail("rope: catch")
	if not await pump_and_let_go(rope, 1, 40.0):
		return fail("rope: let go")
	if not await until_landed(-5, 50.0, 64.0, 150):
		return fail("rope: landing %s" % where())
	return true


func spider_cycle() -> bool:
	var spider: Node2D = nearest("Spider", Vector2(61, -19))
	var top_y := -18.5 * 16.0
	return await until(func() -> bool: return spider.body_center.y > top_y + 90.0, 400) and await until(func() -> bool: return spider.body_center.y < top_y + 60.0, 400)


func play_spider_blocks() -> bool:
	await stop(10)
	if not await hop_cut(53.0, 53.8, 58.0) or not landed_on(-9, 57.0, 58.9):
		return fail("blocks: first block %s" % where())
	if not await spider_cycle():
		return fail("blocks: spider")
	if not await hop_cut(57.2, 58.6, 61.6) or not landed_on(-12, 60.5, 63.4):
		return fail("blocks: second block %s" % where())
	if not await hop_cut(61.6, 63.4, 68.8) or cell().y > -13.9 or cell().x < 65.5:
		return fail("blocks: tall block %s" % where())
	if not await hop_cut(66.6, 66.9, 68.5) or not landed_on(-15, 66.0, 70.0):
		return fail("blocks: step %s" % where())
	if not await hop_cut(68.5, 68.5, 67.2) or not landed_on(-18, 65.5, 68.0):
		return fail("blocks: single block %s" % where())
	if not await hop_cut(67.3, 65.1, 61.9) or not landed_on(-20, 60.5, 63.4):
		return fail("blocks: top block %s" % where())
	return true


func play_planks() -> bool:
	var hops := [[61.9, 61.0, 54.5, "first plank"], [54.5, 54.0, 48.0, "second plank"], [48.0, 47.6, 42.0, "third plank"], [42.0, 40.9, 36.5, "stairs"], [35.4, 35.2, 34.2, "stairs"], [34.3, 33.4, 31.5, "slab"]]
	for hop: Array in hops:
		if not await hop_cut(hop[0], hop[1], hop[2]):
			return fail("%s: %s" % [hop[3], where()])
		await stop(20)
	return true


func play_spring() -> bool:
	if not await run_and_jump_at(33.2, 1, 120):
		return fail("spring: run")
	if not await until(func() -> bool: return player().velocity.y < -500.0, 120):
		return fail("spring: launch %s" % where())
	for i in 240:
		steer_by(37.0)
		await step()
		if interrupted():
			return false
		if i > 10 and landed_on(-42, 33.6, 40.4):
			hold(0)
			return true
	return fail("spring: landing %s" % where())


func play_second_rope() -> bool:
	if not await run_and_jump_at(39.0, 1, 60):
		return fail("rope2: jump")
	var rope: Rope = nearest("Rope", Vector2(46.6, -47.6))
	if not await grab(rope):
		return fail("rope2: catch %s" % where())
	if not await pump_and_let_go(rope, 0, 8.0):
		return fail("rope2: let go")
	if not await until_landed(-42, 56.0, 62.0, 150):
		return fail("rope2: landing %s" % where())
	return true


func play_third_rope() -> bool:
	await stop(20)
	if not await run_and_jump_at(60.0, 1, 60):
		return fail("rope3: jump")
	var rope: Rope = nearest("Rope", Vector2(66.5, -48))
	if not await grab(rope):
		return fail("rope3: catch %s" % where())
	if not await climb(rope, 56.0):
		return fail("rope3: climb")
	if not await pump_and_let_go(rope, 0, 25.0):
		return fail("rope3: let go")
	if not await until_landed(-42, 80.0, 88.0, 150):
		return fail("rope3: landing %s" % where())
	return await climb_stairs()


func climb_stairs() -> bool:
	hold(1)
	var walk := func() -> bool:
		if player().is_on_floor() and player().is_on_wall():
			press("move_up")
		return next_checkpoint_taken()
	return await until(walk, 400) or fail("stairs: %s" % where())


func swing_angle(rope: Rope) -> float:
	var offset: Vector2 = Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


func pump_and_let_go(rope: Rope, turns: int, release_deg: float, direction := 1, max_frames := 900) -> bool:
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
		if turned >= turns and moving == direction and below and previous < release_deg and angle >= release_deg:
			await jump_off_rope(direction)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return false
