extends "res://tests/routes/level02_moves.gd"
## the rooms of the ruin behind the tower of Level 2, in the order one plays them


## the bomb throws him over the thorns, the rope is caught in flight
func _change_places() -> bool:
	await run_to(297.0, 1)
	var bomb := bomb_at(316, -124)
	await until(func() -> bool: return bomb.global_position.x / T < x() + 6.0, 200)
	await jump()
	hold(1)
	await air()
	await stand_at(319.4)
	await until(func() -> bool: return bomb_gap(bomb) < 2.8, 200)
	await jump()
	hold(1)
	var rope := rope_at(331, -137)
	await until(func() -> bool: return x() > 328.8, 60)
	if not await catch_rope(rope, 1, 20):
		return false
	await climb(rope, 125.0)
	if not await onto_floor(rope, 1, -119, 352.3, 358.5):
		return false
	return await air()


## down the shaft, off one lift onto the next one passing below
func _let_go() -> bool:
	var rows: Array[int] = [-112, -99, -86, -73, -60]
	var lifts: Array[Node2D] = []
	for row in rows:
		lifts.append(lift_at(336, row))
	gate = []
	await stand_at(354.5)
	if not await hop(null, 352.4, [-1], goal_of(lifts[0]), 0.4, 2.6):
		return false
	for i in lifts.size():
		if not stands_on(lifts[i]):
			return false
		var left := i % 2 == 0
		gate = [rows[i] + 3.6, rows[i] + 9.2, 320.5 if left else 340.6, 331.4 if left else 351.5]
		var side := -1 if left else 1
		if i < lifts.size() - 1:
			if not await hop(lifts[i], 0, [side, -side], goal_of(lifts[i + 1]), 0.4, 2.6):
				return false
		elif not await hop(lifts[i], 0, [-1, 1], goal_at(320, -40), 1.0, 11.0):
			return false
	gate = []
	if not on_the_row(-40) or not await hop(null, 335.0, [1], goal_at(336, -20), 1.0, 8.0):
		return false
	return y() > -20.6


## the bomb is woken only when the lift is overhead
func _not_yet() -> bool:
	var lift := lift_at(373, -22)
	var bomb := bomb_at(376, -15)
	await until(func() -> bool: return absf(lift_pos(lift).x - 369.0) < 0.6 and lift_ahead(lift, 10).x > lift_pos(lift).x, 600)
	await run_to(351.0, 1)
	hold(1)
	await leave_the_floor()
	await air()
	for k in 900:
		if interrupted() or not is_instance_valid(bomb) or not player().is_on_floor():
			break
		var d := x() - bomb.global_position.x / T
		var late := maxf((absf(d) - 2.7) * 6.0, 0.0)
		var good: bool = d > 0.0 and absf(lift_ahead(lift, int(late) + 48).x + 2.0 - x() - 10.5) < 2.2
		if d > 0.0 and d < 2.75 and good:
			await jump()
			await until(thrown, 20)
			await aim(func(i: int) -> Vector2: return lift_ahead(lift, i) + Vector2(2, 0), 1)
			break
		if absf(d) < 4.4 and not good:
			var to := -1 if d > 0.0 else 1
			hold(to)
			await jump()
			await aim_at(clampf(x() + to * 7.0, 353.0, 377.0), -14, to)
			continue
		hold(0)
		await step()
	if interrupted() or y() > -21.0:
		return false
	return await hop(lift, 0, [1], goal_at(384, -26), 0.5, 4.0, 4.0)


func _with_the_wave() -> bool:
	return await surf(391, 13, 4, 443.0, -26.0)


func _against_the_wave() -> bool:
	await stand_at(448.0)
	return await surf(451, 12, 4, 499.0, -26.0)


## rope, lift, rope, lift, rope
func _relay() -> bool:
	swing_least = 0.0
	swing_quick = 99.0
	await run_to(506.6, 1)
	await jump()
	var rope := rope_at(512, -34)
	if not await catch_rope(rope, 1):
		return false
	await climb(rope, rope.held_length() + 22.0)
	var lift := lift_at(522, -32)
	if not await onto_lift(rope, 1, lift):
		return false
	await ride(lift, 0.7, func() -> bool: return lift_pos(lift).y < -37.4)
	rope = rope_at(519, -45)
	hold(-1)
	await jump()
	if not await catch_rope(rope, -1):
		return false
	await climb(rope, rope.held_length() + 22.0)
	lift = lift_at(506, -46)
	if not await onto_lift(rope, -1, lift):
		return false
	await ride(lift, 1.8, func() -> bool: return lift_pos(lift).y < -51.4)
	rope = rope_at(509, -59)
	hold(1)
	await jump()
	if not await catch_rope(rope, 1):
		return false
	await climb(rope, rope.held_length() + 22.0)
	if not await onto_floor(rope, -1, -59, 491.5, 501.2):
		return false
	await air()
	return on_the_row(-59)


## out of three doors onto ground that is just passing
func _here_and_there() -> bool:
	doors = [[Vector2(492.5, -60.5), Vector2(482.5, -60.5)], [Vector2(468.5, -58.5), Vector2(460.5, -62.5)], [Vector2(447.5, -57.5), Vector2(439.5, -58.5)]]
	var lifts: Array[Node2D] = [lift_at(476, -56), lift_at(459, -57), lift_at(451, -57)]
	await wait(6)
	if not await hop(null, 494.4, [-1], goal_of(lifts[0]), 0.4, 2.6) or not stands_on(lifts[0]):
		return false
	for i in [1, 2]:
		if not await hop(lifts[i - 1], 0, [-1], goal_of(lifts[i]), 0.4, 2.6) or not stands_on(lifts[i]):
			return false
	if not await hop(lifts[2], 0, [-1], goal_at(434, -54), 0.4, 8.0):
		return false
	doors = []
	return on_the_row(-54)


func _wrong_doors() -> bool:
	doors = []
	for tries in 4:
		if await _past_the_wrong_doors():
			return true
		if interrupted() or x() < 433.0:
			return false
		await air()
	return false


## over the low doors and under the high one, changing lifts on the way
func _past_the_wrong_doors() -> bool:
	wrong_doors = [Vector2(421.5, -55.5), Vector2(411.5, -59.5), Vector2(400.5, -55.5), Vector2(388.5, -55.5)]
	var p := lift_at(421, -54)
	var q := lift_at(398, -54)
	await stand_at(436.0)
	if not await hop(null, 434.4, [-1], goal_of(p), 1.6, 3.7) or not stands_on(p):
		return false
	if not await dodge(p, -1, 4.0, goal_of(p), 0.4, 3.6, 419.8) or not stands_on(p) or x() > 433.0:
		return false
	await until(func() -> bool:
		steer(lift_pos(p).x + 2.6, 3.0)
		return lift_pos(p).x < 415.0 and lift_ahead(p, 3).x < lift_pos(p).x, 500)
	hold(-1)
	await until(func() -> bool: return x() < lift_pos(p).x + 0.6, 40)
	press("move_up")
	await wait(3)
	release("move_up")
	await aim(func(k: int) -> Vector2: return lift_ahead(q, k) + Vector2(2.4, 0), -1)
	if not stands_on(q):
		return false
	if not await dodge(q, -1, 4.0, goal_of(q), 0.4, 3.6, 398.8) or not stands_on(q):
		return false
	await until(func() -> bool:
		steer(lift_pos(q).x + 3.0, 3.0)
		return lift_pos(q).x < 391.2, 500)
	if not await dodge(q, -1, 4.0, goal_at(380, -54), 0.8, 6.0, 386.9):
		return false
	return on_the_row(-54) and x() < 387.5


## hangs on the rope while the bomb bursts below, then swings onto the empty table
func _clear_the_table() -> bool:
	swing_least = 0.0
	swing_quick = 99.0
	await run_to(380.4, -1)
	await jump()
	var rope := rope_at(370, -64)
	if not await catch_rope(rope, -1):
		return false
	await climb(rope, rope.held_length() + 22.0)
	var bomb := bomb_at(363, -57)
	for i in 900:
		if interrupted() or not is_instance_valid(bomb):
			break
		hold(pump(player().velocity.x, i, -1))
		await step()
	if not await onto_floor(rope, -1, -56, 359.5, 364.6):
		return false
	await air()
	hold(-1)
	await until(func() -> bool: return y() < -65.0, 90)
	await air()
	return on_the_row(-68)


## wakes the bomb far out, leads it home and lets it throw him up the wall
func _fetch_it() -> bool:
	doors = []
	swing_least = 5.0
	swing_quick = 99.0
	if not await _out_to_the_bomb():
		return false
	var bomb := bomb_at(497, -69)
	await until(func() -> bool: return bomb_gap(bomb) < 3.0, 200)
	if not await _back_over_the_ropes_and_stones():
		return false
	await stand_at(381.0)
	await until_bomb(bomb, func(live: Node2D) -> bool: return live.global_position.x / T < 385.0, 300)
	if not await jump_to(380.4, -1, 368.0, -68):
		return false
	await stand_at(361.6)
	await until(func() -> bool: return bomb_gap(bomb) < 3.2, 300)
	hold(-1)
	await jump()
	await until(thrown, 30)
	hold(-1)
	await wait(16)
	release("move_up")
	await step()
	await jump()
	hold(-1)
	await air()
	return on_the_row(-76)


func _out_to_the_bomb() -> bool:
	for s: Array in [[368.0, 373.4, -72], [374.2, 382.0, -75], [385.0, 393.8, -75]]:
		if not await jump_to(s[0], 1, s[1], s[2]):
			return false
	await run_to(398.2, 1)
	await jump()
	var rope := rope_at(405, -80)
	if not await catch_rope(rope, 1) or not await onto_floor(rope, 1, -70, 414.5, 418.6):
		return false
	await air()
	for s: Array in [[418.2, 428.0, -70], [430.2, 440.0, -70], [442.2, 450.0, -74]]:
		if not await jump_to(s[0], 1, s[1], s[2]):
			return false
	await run_to(452.2, 1)
	await jump()
	rope = rope_at(461, -80)
	if not await catch_rope(rope, 1) or not await onto_point(rope, 1, Vector2(473.4, -76.8)):
		return false
	rope = rope_at(474, -80)
	if not await catch_rope(rope, 1):
		return false
	await climb(rope, 70.0)
	if not await onto_floor(rope, 1, -73, 483.8, 487.4):
		return false
	await air()
	await stand_at(486.0)
	return not interrupted()


func _back_over_the_ropes_and_stones() -> bool:
	var rope := rope_at(474, -80)
	await run_to(484.0, -1)
	await jump()
	if not await catch_rope(rope, -1):
		return false
	await climb(rope, 70.0)
	if not await onto_point(rope, -1, Vector2(461.7, -76.8)):
		return false
	rope = rope_at(461, -80)
	if not await catch_rope(rope, -1) or not await onto_floor(rope, -1, -74, 448.5, 452.5):
		return false
	await air()
	await stand_at(450.6)
	for s: Array in [[448.5, 440.6, -70], [438.7, 428.6, -70], [426.7, 416.6, -70]]:
		if not await jump_to(s[0], -1, s[1], s[2]):
			return false
	await run_to(414.6, -1)
	await jump()
	rope = rope_at(405, -80)
	if not await catch_rope(rope, -1) or not await onto_floor(rope, -1, -75, 393.5, 398.6):
		return false
	await air()
	return await jump_to(393.6, -1, 384.6, -75)


## a spring under a sliding roof
func _the_lid() -> bool:
	var lid := lift_at(357, -85)
	await stand_at(358.4)
	await until(func() -> bool: return lift_pos(lid).x > 358.4 and lift_pos(lid).x < 359.0 and lift_ahead(lid, 5).x < lift_pos(lid).x, 600)
	hold(-1)
	await until(func() -> bool: return player().velocity.y < -400.0, 60)
	hold(0)
	await aim_at(356.5, -85)
	if not on_the_row(-85):
		return false
	await until(func() -> bool: return absf(x() - 356.5) < 1.7, 200)
	await jump()
	var rope := rope_at(356, -98)
	if not await grab(rope, 60):
		return false
	await climb(rope, 20.0)
	await jump_off_rope(1)
	await aim_at(361.5, -95, 1)
	return on_the_row(-95)


## holds still on the ropes while bombs run at him
func _hold_on() -> bool:
	swing_least = 5.0
	swing_quick = 99.0
	await run_to(367.2, 1)
	await jump()
	var rope := rope_at(376, -101)
	if not await catch_rope(rope, 1):
		return false
	var bomb := bomb_at(388, -96)
	await until_bomb(bomb, func(live: Node2D) -> bool: return bomb_gap(live) > 90.0, 300)
	if not await onto_floor(rope, 1, -95, 378.6, 387.0):
		return false
	await air()
	var falling := bomb_at(391, -102)
	await stand_at(388.6)
	await until_bomb(falling, func(_live: Node2D) -> bool: return false, 60)
	await run_to(397.8, 1)
	await jump()
	rope = rope_at(400, -101)
	if not await catch_rope(rope, 1):
		return false
	var last := bomb_at(414, -96)
	await until_bomb(last, func(_live: Node2D) -> bool: return false, 200)
	if not await onto_floor(rope, 1, -95, 403.6, 412.0):
		return false
	await air()
	return on_the_row(-95)


## the bomb on the post is the stepping stone
func _on_its_head() -> bool:
	await run_to(415.2, 1)
	await jump()
	await aim_at(426.8, -95.0, 1)
	if not thrown():
		return false
	await aim_at(441.5, -97, 1)
	return on_the_row(-97)


## off a rope into a door, the next rope is caught coming out of it
func _through_the_wall() -> bool:
	swing_least = 5.0
	swing_quick = 99.0
	doors = []
	await run_to(446.2, 1)
	await jump()
	var rope := rope_at(455, -107)
	if not await catch_rope(rope, 1):
		return false
	await climb(rope, rope.held_length() + 30.0)
	var into_the_first := func(p: Vector2, _k: int, vy: float) -> bool: return absf(p.x - 467.2) < 0.4 and p.y - FEET / T > -112.4 and p.y - FEET / T < -108.4 and vy > -8.0
	if not await swing_until(rope, 1, into_the_first):
		return false
	await until(func() -> bool: return x() > 471.0, 80)
	rope = rope_at(479, -112)
	if not await catch_rope(rope, 1):
		return false
	await climb(rope, 100.0)
	swing_least = 2.0
	swing_quick = 22.0
	var into_the_second := func(p: Vector2, _k: int, vy: float) -> bool: return absf(p.x - 492.2) < 0.4 and p.y - FEET / T > -112.4 and p.y - FEET / T < -105.4 and vy > -8.0
	if not await swing_until(rope, 1, into_the_second):
		return false
	await until(func() -> bool: return x() > 496.0, 80)
	await aim_at(508.5, -97, 1)
	return on_the_row(-97)


## falls round through the door at the bottom until a key can carry him into the window
func _the_well() -> bool:
	await run_to(536.2, 1)
	await jump()
	doors = [[Vector2(541.5, -50.5), Vector2(541.5, -110.5)]]
	var rounds := 0
	var was := y()
	for k in 900:
		if y() < was - 20.0:
			rounds += 1
		was = y()
		if interrupted() or (player().is_on_floor() and k > 5):
			break
		var best := _window_key(k)
		if best == 2:
			var err := INF
			for d: int in [0, -1, 1]:
				var miss := absf(come_down(player().global_position, player().velocity, d, goal_at(541.5, -49.0)))
				if miss < err - 0.02:
					best = d
					err = miss
		hold(best)
		await step()
		release_jump_after_the_peak()
	doors = []
	if interrupted():
		return false
	await stand_at(549.0)
	return on_the_row(-54)


## the first key of a flight that ends in the window, 2 if there is none
func _window_key(k: int) -> int:
	var best := 2
	var err := INF
	for key: int in KEYS:
		for n in range(0, 72, 4):
			var flight := Flight.new(player().global_position, player().velocity)
			for i in 110:
				var c := flight.go(key if i < n else 1, [])
				if c.x < 539.8 and c.y > -95.0 and k > 40:
					break
				if c.x > 543.1 and c.y < -77.6 and c.y > -98.0:
					break
				if c.y < -68.0 and c.x > 545.56:
					flight.p.x = 545.56 * T
					flight.v.x = 0.0
				if c.y > -55.0:
					if c.x > 545.8 and -c.x < err:
						err = -c.x
						best = key if n > 0 else 1
					break
	return best


## planks that sink, always up and across, with a rope as a rest
func _sinking_stairs() -> bool:
	swing_least = 2.0
	swing_quick = 22.0
	span = [559.0, 568.0]
	var planks := all_of("MovingPlatform").filter(func(n: Node) -> bool: return lift_pos(n as Node2D).x > 552.5 and lift_pos(n as Node2D).y < -57.0)
	if not await _onto_the_stone():
		return false
	var under: Node2D = null
	var rightward := true
	for k in 3600:
		if interrupted():
			return false
		if player().is_on_floor():
			under = null
			for plank: Node2D in planks:
				if absf(y() - lift_pos(plank).y) < 0.7 and x() > lift_pos(plank).x - 0.5 and x() < lift_pos(plank).x + 3.5:
					under = plank
			if under == null and y() > -59.0:
				if not await _onto_the_stone():
					return false
				continue
		if under and y() < -111.5:
			span = []
			var rope := rope_at(563, -125)
			var to := 1 if x() < 563.5 else -1
			if await _off_the_last_plank(under, rope, to):
				return await _from_the_last_rope(rope)
			if interrupted():
				return false
			await air()
			under = null
			span = [559.0, 568.0]
			continue
		await _hop_to_the_next_plank(planks, under)
		var left := lift_pos(under).x + 0.4 if under else 562.4
		var right := lift_pos(under).x + 2.6 if under else 564.6
		if x() < left + 0.25:
			rightward = true
		if x() > right - 0.25:
			rightward = false
		steer(right if rightward else left, 3.0)
		await step()
	return false


## from the yard or the tower floor, the way up always starts on the stone
func _onto_the_stone() -> bool:
	if y() > -55.0 and not await _jump_until(555.0, 557.4, 560.0, -56):
		return false
	return await _jump_until(559.8, 560.4, 563.4, -60)


## a plank on its way back under the floor line can be in the way, he waits and jumps again
func _jump_until(wait_x: float, from_x: float, to: float, row: float) -> bool:
	for tries in 6:
		if await jump_to(from_x, 1, to, row):
			return true
		if interrupted():
			break
		await stand_at(wait_x)
		await wait(20)
	return false


func _hop_to_the_next_plank(planks: Array, under: Node2D) -> void:
	for plank: Node2D in planks:
		var d := 1 if lift_pos(plank).x > 562.0 else -1
		if under and absf(lift_pos(plank).x - lift_pos(under).x) < 1.0:
			continue
		if y() - lift_pos(plank).y < 0.5 or y() - lift_pos(plank).y > 6.5:
			continue
		if absf(lift_ahead(plank, 55 if under == null else 40).x - (565.0 if d > 0 else 559.0)) > 0.4:
			continue
		var goal := goal_of(plank)
		for key: int in [0, d, -d]:
			var miss := come_down(player().global_position, Vector2(player().velocity.x, -370.0), key, goal, 0, true)
			if miss < INF and miss > 0.3 and miss < 2.7 and player().is_on_floor():
				await jump()
				await aim(func(i: int) -> Vector2: return goal.call(i) + Vector2(1.5, 0), 0, 300, true)
				return


func _off_the_last_plank(plank: Node2D, rope: Rope, to: int) -> bool:
	var rim := 0.6 if to > 0 else 2.4
	for i in 40:
		steer(lift_pos(plank).x + rim, 3.0)
		await step()
		if absf(x() - lift_pos(plank).x - rim) < 0.3:
			break
	hold(to)
	await wait(5)
	await jump()
	return await catch_rope(rope, to)


func _from_the_last_rope(rope: Rope) -> bool:
	await climb(rope, 24.0)
	if not await onto_floor(rope, -1, -121, 552.0, 558.2):
		return false
	await air()
	if not await jump_to(552.4, -1, 549.0, -124):
		return false
	return await jump_to(548.6, -1, 544.5, -127)


## from bomb to bomb to the door without ground, one of them rides a lift
func _powder_trail() -> bool:
	swing_least = 2.0
	swing_quick = 16.0
	await run_to(537.3, -1)
	await jump()
	await aim_at(526.2, -126.0, -1)
	if not thrown():
		return false
	await aim_at(514.2, -126.0, -1)
	if not thrown():
		return false
	var rope := rope_at(502, -138)
	if not await catch_rope(rope, -1, 120):
		return false
	var lift := lift_at(484, -123)
	# the bomb rides further left after a death than on the first visit
	var rider := bomb_at(lift_ahead(lift, 0).x + 1.5, -124)
	var seat := rider.global_position.x / T - lift_ahead(lift, 0).x
	var onto_the_rider := func(p: Vector2, k: int, vy: float) -> bool:
		var at_ := lift_ahead(lift, k)
		var off := p.x - at_.x - seat
		return vy > 0.0 and p.y > -125.0 and p.y < -124.0 and off > -0.9 and off < -0.2 and at_.x < 482.0
	if not await swing_until(rope, -1, onto_the_rider):
		return false
	await aim(func(k: int) -> Vector2: return lift_ahead(lift, k) + Vector2(seat - 0.2, -2.0), -1)
	if not thrown():
		return false
	await aim_at(470.2, -126.0, -1)
	if not thrown():
		return false
	await aim_at(459.2, -128.0, -1)
	if not thrown():
		return false
	rope = rope_at(448, -138)
	if not await catch_rope(rope, -1, 120):
		return false
	lift = lift_at(425, -126)
	if not await onto_lift(rope, -1, lift) or not await hop(lift, 0, [-1], goal_at(407.2, -128), 0.0, 0.8) or not thrown():
		return false
	await aim_at(395.2, -128.0, -1)
	if not thrown():
		return false
	await aim_at(381.0, -130.0, -1)
	if not on_the_row(-130):
		return false
	# he hops into the ring, from the floor he only brushes its rim
	await run_to(366.0, -1)
	await jump()
	return await until(func() -> bool: return level.is_completed(), 120)
