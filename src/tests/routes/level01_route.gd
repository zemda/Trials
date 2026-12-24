extends LevelRoute
## Level 1


func _init() -> void:
	super("res://levels/level01/Level01.tscn")
	leg("climb", _climb)
	leg("into the hill", _into_the_hill, Vector2(105.5, -55))
	new_leg("under the hill", _under_the_hill, Vector2(320.5, -105))
	new_leg("tower", _tower, Vector2(316.5, -45))
	new_leg("quarry", _quarry, Vector2(374.5, -115))
	new_leg("cliff", _cliff, Vector2(451.5, -83))
	new_leg("together", _peak, Vector2(261.5, -139))


func _climb() -> bool:
	return await play_ground() and await play_first_rope() and await play_spider_blocks() and await play_planks() and await play_spring() and await play_second_rope() and await play_third_rope()


func _into_the_hill() -> bool:
	return await _pits() and await stand_at(147.5) and await _settle() and await _last_pit() and await _long_ropes() and await _needles_eye() and await _scales()


func _under_the_hill() -> bool:
	return await _still_rope() and await _low_hall() and await _three_pendulums() and await _under_the_lip() and await _run_up() and await _sitting_one()


func _tower() -> bool:
	return await _well() and await _stair_of_scales() and await _onto_the_spring() and await _on_foot() \
			and await _catch_at_the_top() and await _backwards() and await _beam_you_hang_from() and await _rope_too_high()


func _quarry() -> bool:
	return await _leaning_springs() and await _half_cut_stone() and await _loading_planks() and await _two_throws() and await _flue()


func _cliff() -> bool:
	return await _rigging() and await _shot_into_the_rope() and await _thorn_mast() and await _two_bows() and await _between_the_stones() and await _cleft_out()


func _peak() -> bool:
	return await _together() and await _top_of_the_throw() and await _great_swing()


# the seesaw of the last pit is only met right after a pause
func _settle() -> bool:
	await wait(90)
	return true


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


## `open` is asked every tick, the let go waits until it agrees
func pump_and_let_go(rope: Rope, turns: int, release_deg: float, direction := 1, max_frames := 900, open := Callable()) -> bool:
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
		var agreed: bool = not open.is_valid() or open.call()
		if agreed and turned >= turns and moving == direction and below and previous < release_deg and angle >= release_deg:
			await jump_off_rope(direction)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return false


func rope_at(x: float, y: float) -> Rope:
	return nearest("Rope", Vector2(x + 0.5, y)) as Rope


func at_length(rope: Rope, held: float) -> void:
	await climb(rope, held * T, 300)


func swing(rope: Rope, turns: int, deg: float, direction: int) -> bool:
	return await pump_and_let_go(rope, turns, deg, direction, 700)


## flies on toward direction and takes the rope when it is in reach
func catch(rope: Rope, direction: int, max_frames := 200) -> bool:
	for i in max_frames:
		hold(direction)
		if rope.is_in_reach(player()) and i % 2 == 0:
			press("attach_rope")
		else:
			release("attach_rope")
		await step()
		if rope.is_held():
			release("attach_rope")
			release("move_up")
			hold(0)
			return true
		if interrupted() or (i > 5 and player().is_on_floor()):
			break
	release("attach_rope")
	return false


func leap(jump_x: float, direction: int, rope: Rope, from := INF) -> bool:
	if from != INF:
		await stand_at(from)
	await run_and_jump_at(jump_x, direction, 700)
	return await catch(rope, direction, 100)


func land(row: float, min_x: float, max_x: float, aim: float, max_frames := 200) -> bool:
	for i in max_frames:
		steer(aim)
		if player().velocity.y > 0.0 and not player().is_on_wall():
			release("move_up")
		await step()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			break
	hold(0)
	for i in 40:
		if not player()._is_in_knockback:
			break
		await step()
	return landed_on(row, min_x, max_x)


func plank_land(x: float, row: float, rest := 25) -> bool:
	var plank := nearest("Plank", Vector2(x, row))
	for i in 200:
		steer(plank.global_position.x / T)
		if player().velocity.y > 0.0:
			release("move_up")
		await step()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			break
	if absf(cell().x - plank.global_position.x / T) > 1.9 or cell().y > row + 1.5:
		return false
	await stop(rest)
	return player().is_on_floor() and absf(cell().x - plank.global_position.x / T) < 1.9


## swings toward the wall on `side` until it touches, airborne and no longer rising fast
func to_the_wall(side: int) -> bool:
	for i in 160:
		press("move_up")
		hold(side)
		await step()
		if interrupted() or (i > 4 and player().is_on_floor()):
			return false
		if i > 4 and player().is_on_wall() and player().velocity.y > -110.0:
			return true
	return false


func kick_off(side: int) -> bool:
	if not await to_the_wall(side):
		return false
	hold(0)
	await step()
	hold(-side)
	await wait(2)
	return true


## wall jumps up the slit at x and leaves it toward `out` above row
func up_the_slit(x: float, row: float, out: int) -> void:
	await stand_at(x)
	hold(-1)
	await jump()
	var side := -1
	for i in 500:
		press("move_up")
		if player().is_on_wall() and player().velocity.y > -40.0 and not player().is_on_floor():
			hold(0)
			await step()
			side = 1 if cell().x < x else -1
		hold(side)
		await step()
		if interrupted() or (cell().y < row - 0.4 and player().velocity.x * out > 60.0):
			break


## hangs still under the rope's anchor
func calm(rope: Rope) -> void:
	var still := 0
	for i in 300:
		var speed := player().velocity.x
		hold(-signi(roundi(speed / 12.0)))
		await step()
		var off := absf(Rope.hands_of(player()).x - rope.global_position.x)
		still = still + 1 if absf(speed) < 14.0 and off < 8.0 else 0
		if still > 6 or interrupted():
			break
	hold(0)


## climbs to held tiles without letting the rope swing out
func climb_calm(rope: Rope, held: float) -> bool:
	var way := "climb_rope_up" if rope.held_length() > held * T else "climb_rope_down"
	press(way)
	for i in 500:
		hold(-signi(roundi(player().velocity.x / 12.0)))
		await step()
		if interrupted() or not rope.is_held() or absf(rope.held_length() - held * T) < 3.0:
			break
	release(way)
	hold(0)
	return rope.is_held() and deaths == 0


func _long_ropes() -> bool:
	var first := rope_at(160, -94)
	var second := rope_at(171, -112)
	await stand_at(153.5)
	if not await leap(156.3, 1, first):
		return fail("long ropes: first rope")
	await at_length(first, 10.0)
	if not await swing(first, 1, 50.0, 1) or not await catch(second, 1):
		return fail("long ropes: second rope")
	await at_length(second, 9.0)
	if not await swing(second, 2, 35.0, 1) or not await land(-104.0, 184.0, 204.9, 198.0):
		return fail("long ropes: wall")
	return true


func _needles_eye() -> bool:
	var first := rope_at(211, -112)
	var second := rope_at(228, -109)
	var third := rope_at(254, -112)
	if not await leap(204.3, 1, first):
		return fail("needle: first rope")
	await at_length(first, 10.1)
	if not await swing(first, 2, 18.0, 1) or not await land(-92.0, 221.0, 235.0, 224.0):
		return fail("needle: first window")
	if not await leap(225.5, 1, second, 222.5):
		return fail("needle: second rope")
	await at_length(second, 10.0)
	if not await swing(second, 2, 25.0, 1) or not await land(-97.0, 239.0, 264.0, 246.0):
		return fail("needle: second window")
	if not await leap(251.0, 1, third, 247.0):
		return fail("needle: third rope")
	await at_length(third, 8.0)
	if not await swing(third, 2, 30.0, 1) or not await land(-103.0, 263.5, 269.0, 266.5):
		return fail("needle: third window")
	return true


func _scales() -> bool:
	var ropes := [rope_at(274, -109), rope_at(289, -109), rope_at(304, -109)]
	if not await leap(268.6, 1, ropes[0]):
		return fail("scales: first rope")
	for k in 3:
		await at_length(ropes[k], 6.0)
		if not await swing(ropes[k], 1, 55.0, 1) or not await plank_land(283.5 + 15.0 * k, -102.4):
			return fail("scales: plank %d" % (k + 1))
		if k < 2:
			await jump()
			if not await catch(ropes[k + 1], 1, 90):
				return fail("scales: rope %d" % (k + 2))
	await jump()
	if not await land(-104.0, 316.5, 323.0, 319.0):
		return fail("scales: out")
	return await walk_to_the_checkpoint()


func _still_rope() -> bool:
	var rope := rope_at(326, -109)
	if not await leap(322.2, 1, rope):
		return fail("still rope: catch")
	await calm(rope)
	if not await climb_calm(rope, 24.2):
		return fail("still rope: climb")
	await jump_off_rope(-1)
	return await land(-81.0, 314.0, 323.2, 319.0) or fail("still rope: window")


func _low_hall() -> bool:
	var ropes := [rope_at(300, -78), rope_at(290, -78), rope_at(280, -78)]
	hold(-1)
	await until(func() -> bool: return player().is_on_floor() and cell().y > -71.0, 200)
	if not await leap(308.0, -1, ropes[0]):
		return fail("low hall: first rope")
	for k in 2:
		await at_length(ropes[k], 4.7)
		if not await swing(ropes[k], 1, 0.0, -1) or not await catch(ropes[k + 1], -1):
			return fail("low hall: rope %d" % (k + 2))
	await at_length(ropes[2], 4.5)
	if not await swing(ropes[2], 1, 25.0, -1) or not await land(-70.0, 267.0, 275.0, 271.0):
		return fail("low hall: ledge")
	return true


## lets go right behind the spider, while its thread leans between 8 and 41 degrees and moves on
func swing_behind(rope: Rope, direction: int, thread: Vector2) -> bool:
	var spider := nearest("Spider", thread + Vector2(0.5, 5.0))
	var last := [0.0]
	var behind := func() -> bool:
		var offset := spider.global_position - (thread + Vector2(0.5, 0.0)) * T
		var lean := rad_to_deg(atan2(offset.x, offset.y)) * direction
		var leaving: bool = lean > last[0]
		last[0] = lean
		return leaving and lean >= 8.0 and lean <= 41.0
	return await pump_and_let_go(rope, 1, 8.0, direction, 1500, behind)


func _three_pendulums() -> bool:
	var ropes := [rope_at(261, -78), rope_at(249, -78), rope_at(237, -78), rope_at(225, -78)]
	if not await leap(268.4, -1, ropes[0]):
		return fail("pendulums: first rope")
	for k in 3:
		await at_length(ropes[k], 5.0)
		if not await swing_behind(ropes[k], -1, Vector2(255.0 - 12.0 * k, -78)) or not await catch(ropes[k + 1], -1):
			return fail("pendulums: rope %d" % (k + 2))
	await at_length(ropes[3], 5.0)
	if not await swing(ropes[3], 1, 25.0, -1) or not await land(-70.0, 205.0, 218.0, 214.0):
		return fail("pendulums: ledge")
	return true


func _under_the_lip() -> bool:
	var first := rope_at(200, -78)
	var second := rope_at(218, -59)
	if not await leap(205.3, -1, first):
		return fail("lip: first rope")
	await at_length(first, 20.0)
	if not await swing(first, 1, 5.0, 1) or not await land(-56.0, 205.0, 214.0, 209.0):
		return fail("lip: cave")
	if not await leap(213.3, 1, second):
		return fail("lip: second rope")
	await at_length(second, 12.5)
	if not await swing(second, 1, 18.0, 1) or not await land(-44.0, 226.0, 236.0, 230.0):
		return fail("lip: opening")
	return true


func _run_up() -> bool:
	hold(1)
	await until(func() -> bool: return player().velocity.y < -300.0, 300)
	return await land(-44.0, 257.0, 263.0, 259.0) or fail("run-up: ledge")


func _sitting_one() -> bool:
	var ropes := [rope_at(269, -60), rope_at(287, -60), rope_at(305, -56)]
	if not await leap(262.3, 1, ropes[0]):
		return fail("sitting one: first rope")
	await at_length(ropes[0], 8.0)
	if not await swing(ropes[0], 2, 58.0, 1) or not await land(-46.0, 276.0, 281.0, 278.0):
		return fail("sitting one: first stone")
	if not await leap(278.3, 1, ropes[1], 276.6):
		return fail("sitting one: second rope")
	await at_length(ropes[1], 8.0)
	if not await swing(ropes[1], 2, 58.0, 1) or not await land(-46.0, 294.0, 299.4, 296.0):
		return fail("sitting one: second stone")
	if not await leap(298.4, 1, ropes[2], 295.4):
		return fail("sitting one: third rope")
	await at_length(ropes[2], 8.0)
	if not await swing(ropes[2], 1, 45.0, 1) or not await land(-44.0, 312.8, 321.0, 316.0):
		return fail("sitting one: ledge")
	return await walk_to_the_checkpoint()


func _well() -> bool:
	var first := rope_at(330, -37)
	var second := rope_at(326, -27)
	hold(1)
	await until(func() -> bool: return cell().x > 322.6, 100)
	if not await catch(first, 1):
		return fail("well: first rope")
	await at_length(first, 3.5)
	await calm(first)
	await jump_off_rope(0)
	for i in 60:
		steer(328.2)
		await step()
		if cell().y > -30.0 and i > 20:
			break
	if not await catch(second, -1):
		return fail("well: second rope")
	await at_length(second, 6.5)
	if not await swing(second, 2, 45.0, -1) or not await land(-17.0, 311.0, 321.6, 317.0):
		return fail("well: exit")
	return true


func _stair_of_scales() -> bool:
	await run_and_jump_at(311.4, -1, 300)
	for k in 4:
		if not await plank_land(305.5 - 5.0 * k, -18.4 - 2.0 * k, 18):
			return fail("stair of scales: plank %d" % (k + 1))
		hold(-1)
		await wait(3)
		await jump()
	return await land(-26.0, 275.5, 286.5, 283.5) or fail("stair of scales: ledge")


func _onto_the_spring() -> bool:
	var ropes := [rope_at(267, -34), rope_at(245, -34), rope_at(223, -34)]
	if not await leap(276.4, -1, ropes[0]):
		return fail("spring hall: first rope")
	for k in 2:
		await at_length(ropes[k], 7.5)
		if not await swing(ropes[k], 1, 40.0, -1):
			return fail("spring hall: swing %d" % (k + 1))
		var pad: float = [250.5, 228.5][k]
		for i in 200:
			steer(pad)
			await step()
			if interrupted() or (i > 20 and (player().velocity.y < -400.0 or player().is_on_floor())):
				break
		if player().velocity.y > -400.0:
			if deaths > 0 or not landed_on(-14.0, 247.0, 254.0):
				return fail("spring hall: spring %d" % (k + 1))
			await run_to(pad)
		if not await catch(ropes[k + 1], -1):
			return fail("spring hall: rope %d" % (k + 2))
	await at_length(ropes[2], 7.5)
	if not await swing(ropes[2], 1, 25.0, -1):
		return fail("spring hall: last swing")
	return await land(-18.0, 203.5, 212.4, 208.0) or landed_on(-1.0, 197.0, 206.0) or fail("spring hall: ledge")


func _on_foot() -> bool:
	hold(-1)
	await until(func() -> bool: return cell().y > -2.0 and player().is_on_floor(), 400)
	for x: float in [214.0, 225.0, 236.0, 247.0, 270.0, 281.0]:
		await run_and_jump_at(x - 2.3, 1)
		await until(func() -> bool: return player().is_on_floor() or interrupted(), 90)
		if interrupted():
			return fail("on foot: bed before %.0f" % x)
	for x: float in [308.2, 312.2]:
		await run_and_jump_at(x, 1)
		await until(func() -> bool: return player().is_on_floor(), 90)
	await run_to(335.5, 1)
	return cell().y < -6.5 or fail("on foot: steps")


func _catch_at_the_top() -> bool:
	var first := rope_at(347, -38)
	var second := rope_at(357, -50)
	hold(1)
	await until(func() -> bool: return player().velocity.y < -300.0, 200)
	if not await catch(first, 1):
		return fail("catch: first rope")
	await at_length(first, 10.0)
	if not await swing(first, 2, 55.0, 1) or not await land(-28.0, 358.0, 364.0, 362.5):
		return fail("catch: ledge")
	hold(-1)
	await until(func() -> bool: return player().velocity.y < -300.0, 100)
	if not await catch(second, -1):
		return fail("catch: second rope")
	await at_length(second, 10.0)
	if not await swing(second, 2, 45.0, -1) or not await land(-48.0, 337.5, 345.0, 341.0):
		return fail("catch: out")
	return true


func _backwards() -> bool:
	var first := rope_at(351, -61)
	var second := rope_at(348, -75)
	if not await leap(344.3, 1, first):
		return fail("backwards: first rope")
	await at_length(first, 6.5)
	if not await swing(first, 2, 35.0, -1) or not await land(-57.0, 338.0, 342.0, 339.6):
		return fail("backwards: ledge")
	if not await leap(341.3, 1, second, 338.7):
		return fail("backwards: second rope")
	await at_length(second, 8.0)
	if not await swing(second, 2, 40.0, 1) or not await land(-71.0, 356.0, 368.0, 360.0):
		return fail("backwards: out")
	return true


func _beam_you_hang_from() -> bool:
	var first := rope_at(347, -87)
	var second := rope_at(360, -98)
	await stand_at(366.5)
	press("move_up")
	await step()
	if not await kick_off(1) or not await land(-76.0, 356.0, 364.4, 361.5):
		return fail("beam: onto the slab")
	if not await leap(351.0, -1, first):
		return fail("beam: first rope")
	await at_length(first, 7.5)
	if not await swing(first, 2, 45.0, -1) or not await kick_off(-1) or not await land(-89.0, 343.0, 354.5, 347.0):
		return fail("beam: first beam")
	if not await leap(353.3, 1, second):
		return fail("beam: second rope")
	await at_length(second, 7.5)
	if not await swing(second, 2, 45.0, 1) or not await kick_off(1) or not await land(-100.0, 353.5, 364.0, 359.0):
		return fail("beam: second beam")
	await stand_at(360.5)
	await run_and_jump_at(357.0, -1)
	return await land(-104.0, 348.0, 354.4, 352.6) or fail("beam: top")


func _rope_too_high() -> bool:
	var rope := rope_at(341, -125)
	await run_and_jump_at(339.6, -1)
	if not await to_the_wall(-1):
		return fail("high rope: wall")
	release("move_up")
	await step()
	press("move_up")
	await step()
	if not await catch(rope, 1):
		return fail("high rope: catch")
	await at_length(rope, 9.0)
	if not await swing(rope, 1, 40.0, 1) or not await land(-114.0, 355.5, 372.0, 362.0):
		return fail("high rope: door")
	return await walk_to_the_checkpoint()


func _leaning_springs() -> bool:
	hold(1)
	await until(func() -> bool: return player().velocity.y < -300.0, 200)
	if not await land(-112.0, 394.0, 401.0, 397.0):
		return fail("springs: first stone")
	hold(1)
	await until(func() -> bool: return player().velocity.y < -300.0, 200)
	if not await land(-118.0, 409.0, 416.0, 412.5):
		return fail("springs: second stone")
	hold(1)
	await until(func() -> bool: return cell().x > 416.5, 100)
	if await land(-62.0, 416.0, 426.4, 421.0, 400):
		return true
	return (deaths == 0 and cell().y > -61.7 and cell().y < -49.0) or fail("springs: the fall")


func _half_cut_stone() -> bool:
	var rope := rope_at(397, -57)
	hold(1 if cell().x < 426.4 else -1)
	await until(func() -> bool: return player().is_on_floor() and cell().y > -50.5, 200)
	if not await leap(409.6, -1, rope):
		return fail("stone: rope")
	await at_length(rope, 30.0)
	return await swing(rope, 2, 32.0, 1) and await land(-22.0, 420.6, 433.0, 425.0) or fail("stone: ledge under it")


func _loading_planks() -> bool:
	await stand_at(428.0)
	await run_and_jump_at(432.5, 1)
	for k in 4:
		hold(1)
		for i in 100:
			if player().velocity.y > 0.0:
				release("move_up")
			await step()
			if interrupted() or (i > 3 and player().is_on_floor()):
				break
		if interrupted() or cell().y > -20.5:
			return fail("planks: plank %d" % (k + 1))
		await wait(3)
		await jump()
	return await land(-22.0, 488.6, 509.0, 492.0) or fail("planks: far side")


func _two_throws() -> bool:
	var first := rope_at(495, -42)
	var second := rope_at(506, -60)
	if not await leap(490.8, 1, first, 489.6):
		return fail("throws: first rope")
	await at_length(first, 10.0)
	if not await swing(first, 2, 40.0, 1) or not await land(-41.0, 513.4, 519.0, 516.5):
		return fail("throws: first ledge")
	if not await leap(514.6, -1, second, 517.8):
		return fail("throws: second rope")
	await at_length(second, 10.0)
	if not await swing(second, 2, 60.0, -1) or not await land(-64.0, 483.0, 493.6, 488.0):
		return fail("throws: second ledge")
	return true


func _flue() -> bool:
	var first := rope_at(456, -76)
	var second := rope_at(461, -88)
	await run_and_jump_at(454.6, -1)
	if not await kick_off(-1) or not await catch(first, 1):
		return fail("flue: first rope")
	await at_length(first, 3.0)
	if not await swing(first, 2, 40.0, 1) or not await kick_off(1) or not await catch(second, -1):
		return fail("flue: second rope")
	await at_length(second, 5.0)
	if not await swing(second, 2, 35.0, -1):
		return fail("flue: last swing")
	var through := await land(-82.0, 448.4, 453.5, 451.2)
	if not through and landed_on(-78.0, 452.0, 458.5):
		await stand_at(456.0)
		await run_and_jump_at(454.6, -1)
		through = await land(-82.0, 448.4, 453.5, 451.2)
	if not through:
		return fail("flue: door")
	return await walk_to_the_checkpoint()


func _rigging() -> bool:
	var ropes := [rope_at(447, -97), rope_at(444, -114), rope_at(437, -132)]
	await run_and_jump_at(449.8, -1)
	if not await catch(ropes[0], -1):
		return fail("rigging: first rope")
	await at_length(ropes[0], 3.5)
	await jump_off_rope(-1)
	if not await catch(ropes[1], -1):
		return fail("rigging: second rope")
	await at_length(ropes[1], 5.0)
	if not await swing(ropes[1], 1, 20.0, -1) or not await catch(ropes[2], -1):
		return fail("rigging: third rope")
	await at_length(ropes[2], 9.0)
	await calm(ropes[2])
	await jump_off_rope(1)
	return await land(-118.0, 440.5, 458.0, 444.0) or fail("rigging: top of the cliff")


func _shot_into_the_rope() -> bool:
	var rope := rope_at(478, -140)
	hold(1)
	await until(func() -> bool: return player().velocity.x > 400.0, 200)
	if not await catch(rope, 1):
		return fail("shot: rope")
	return await swing(rope, 0, 38.0, 1) and await land(-122.0, 486.5, 493.5, 490.5) or fail("shot: ledge")


## leans out to `side` and climbs past the thorns until held tiles are left
func lean_up(rope: Rope, side: int, held: float) -> bool:
	var middle := rope.global_position.x / T
	hold(side)
	await until(func() -> bool: return (cell().x - middle) * side > 1.9, 90)
	press("climb_rope_up")
	for i in 200:
		hold(side)
		await step()
		if interrupted() or not rope.is_held() or rope.held_length() < held * T:
			break
	release("climb_rope_up")
	return rope.is_held() and deaths == 0


func _thorn_mast() -> bool:
	var rope := rope_at(502, -157)
	if not await leap(498.6, 1, rope):
		return fail("mast: rope")
	await calm(rope)
	if not await lean_up(rope, -1, 17.2) or not await lean_up(rope, 1, 8.2):
		return fail("mast: thorns")
	await at_length(rope, 3.0)
	return await swing(rope, 0, 15.0, -1) and await land(-152.0, 492.5, 499.5, 496.5) or fail("mast: stone")


func _two_bows() -> bool:
	for k in 2:
		hold(-1)
		await until(func() -> bool: return player().velocity.x < -400.0, 300)
		if not await land([-138.0, -130.0][k], [434.0, 371.0][k], [466.0, 387.5][k], [455.0, 377.0][k], 300):
			return fail("bows: bow %d" % (k + 1))
	hold(-1)
	return await until(func() -> bool: return cell().x < 337.0, 400) or fail("bows: loft")


func _between_the_stones() -> bool:
	var first := rope_at(295, -133)
	var second := rope_at(281, -133)
	hold(-1)
	await until(func() -> bool: return player().is_on_floor() and cell().y > -115.5, 300)
	await up_the_slit(309.0, -125.0, -1)
	if not await land(-125.0, 301.5, 307.5, 304.5):
		return fail("stones: slit")
	if not await leap(302.4, -1, first, 305.5):
		return fail("stones: first rope")
	await at_length(first, 6.5)
	if not await swing(first, 2, 40.0, -1) or not await catch(second, -1):
		return fail("stones: second rope")
	await at_length(second, 7.0)
	return await swing(second, 2, 40.0, -1) and await land(-124.0, 254.0, 269.0, 264.0) or fail("stones: ledge")


func _cleft_out() -> bool:
	await up_the_slit(256.0, -138.0, 1)
	if not await land(-138.0, 257.6, 268.0, 261.0):
		return fail("cleft: ledge")
	return await walk_to_the_checkpoint()


func _together() -> bool:
	var ropes := [rope_at(276, -152), rope_at(299, -152), rope_at(320, -152)]
	if not await leap(267.2, 1, ropes[0]):
		return fail("together: first rope")
	await at_length(ropes[0], 9.0)
	if not await swing(ropes[0], 1, 40.0, 1):
		return fail("together: first swing")
	if not await land(-143.0, 288.0, 293.0, 290.0) and not landed_on(-145.0, 292.4, 294.5):
		return fail("together: first stone")
	if not await leap(290.6, 1, ropes[1], 288.9):
		return fail("together: second rope")
	await at_length(ropes[1], 9.0)
	if not await swing(ropes[1], 2, 55.0, 1) or not await land(-143.0, 310.0, 315.4, 312.0):
		return fail("together: second stone")
	if not await leap(314.4, 1, ropes[2], 311.4):
		return fail("together: third rope")
	await at_length(ropes[2], 9.8)
	return await swing(ropes[2], 1, -8.0, 1) and await land(-138.0, 327.5, 338.0, 333.0) or fail("together: out")


func _top_of_the_throw() -> bool:
	hold(1)
	await until(func() -> bool: return player().velocity.y < -300.0, 400)
	if not await kick_off(1) or not await land(-153.0, 355.4, 364.5, 360.0):
		return fail("throw: wall")
	await stand_at(361.0)
	await run_and_jump_at(356.4, -1)
	return await land(-157.0, 337.5, 349.5, 345.0) or fail("throw: platform")


func _great_swing() -> bool:
	var rope := rope_at(262, -172)
	if not await leap(274.4, -1, rope):
		return fail("great swing: rope")
	await at_length(rope, 15.0)
	if not await swing(rope, 1, 35.0, -1):
		return fail("great swing: let go")
	for i in 400:
		steer(212.0)
		await step()
		if interrupted() or (player().is_on_floor() and (cell().y > -116.0 or cell().x > 233.0)):
			break
	hold(-1)
	return await until(func() -> bool: return level.is_completed(), 240) or fail("great swing: door")
