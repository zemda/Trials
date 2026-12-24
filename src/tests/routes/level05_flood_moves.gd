extends "res://tests/routes/level05_hall_moves.gd"
## The two floods and the Great Eye.

## cell where he waits for the blast and cell he falls at, per cracked floor of the falling house
const FLOORS := {-161: [767.0, 771.0], -151: [777.0, 773.5], -141: [765.0, 769.0], -131: [771.5, 771.5], -121: [770.0, 774.0], -111: [775.0, 775.0]}
const ROPE_ANGLE := 10.0
## ticks between the first spider passing and the step on the first spring
const SPRING_DELAY := 40
const FOXHOLES := [790.5, 777.5, 764.5]


## up out of the niche, the first flood starts here
func play_house_door() -> bool:
	await stand_at(756.0)
	return await climb_shaft(-171.3, 1, 1) or fail("house: up to the door")


func assassin_near() -> Assasin:
	var best: Assasin = null
	for enemy: Node2D in get_tree().get_nodes_in_group("Enemies"):
		if enemy is Assasin and absf(enemy.global_position.y / T - cell().y) < 4.0 and (best == null or absf(enemy.global_position.x - player().global_position.x) < absf(best.global_position.x - player().global_position.x)):
			best = enemy
	return best


## lets each floor's assassin blow itself up and falls through the hole it leaves
func play_house() -> bool:
	hold(1)
	await run_to(764.0, 1)
	for row: int in FLOORS:
		var stand: float = FLOORS[row][0]
		await drift_to(stand, row, 761, 782, 200)
		await stand_at(stand, 200)
		var hole := INF
		for i in 400:
			var assassin := assassin_near()
			if assassin != null:
				hole = assassin.global_position.x / T
			elif hole != INF:
				break
			await step()
			if interrupted():
				break
		for i in 200:
			steer(clampf(FLOORS[row][1], hole - 3.5, hole + 3.5))
			await step()
			if interrupted() or cell().y > row + 1.5:
				break
		if interrupted():
			return fail("house: the floor at %d" % row)
	return await drift_to(775.0, -93, 773, 782, 200) or fail("house: land on the pedestal")


## the Wisp shoots the plug away from under him, then through the cellar to the wing
func play_wet_pen() -> bool:
	await stand_at(775.0)
	var wisp := wisp_near(Vector2(774, -109))
	for i in 6:
		if interrupted() or cell().y > -92.0:
			break
		await stand_at(777.6 if i % 2 == 0 else 778.4, 90)
		await until(func() -> bool: return wisp.aim_locked, 300)
		await jump()
		await drift_to(780.8, -93, -INF, INF, 80)
		await until(func() -> bool: return wisp_state(wisp) in [&"RECOVER", &"RETURN"], 60)
		for x in [776, 777, 778]:
			if blocks_left(block_cells(x, x + 1, -93, -92)) == 0:
				await run_to(x + 1.0, 0)
				await stop()
				await until(func() -> bool: return cell().y > -84.0, 60)
				break
	hold(1)
	return await run_to(802.0, 1) or fail("wet pen: to the foot of the wing")


## waits for the spider to clear the lane, climbs it and steps onto the pillar
func pillar(spider: Spider, top: float, low: float, clockwise: bool, land: float) -> bool:
	var ready := func() -> bool:
		var at := spider.global_position / T
		var near_top := at.y < top + (low - top) * 0.35
		var over := absf(at.y - top) < 1.2
		if clockwise:
			return (over and at.x > 805.5) or (near_top and at.x > 809.6)
		return (over and at.x < 809.0) or (near_top and at.x < 805.4)
	await until(ready, 900)
	hold(1 if clockwise else -1)
	await jump()
	var ok := await wall_climb(func() -> bool: return cell().y <= top - 1.2)
	await drift_to(land, top)
	await stand_at(land)
	return ok


## wall jumps up one lane of the wing and leaves it over the pillar at `top`
func mount(top: float, wall: int, x: float, jumps := true, first := 0) -> bool:
	if jumps:
		hold(first if first != 0 else -wall)
		await jump()
	press("move_up")
	for i in 900:
		await step()
		if interrupted():
			return false
		var v := player().velocity
		if v.y < 0.0 and v.x * wall < -60.0 and cell().y < top + 3.0 and cell().y - v.y * v.y / 1960.0 / T < top - 0.4:
			return await drift_to(x, top, 804, 811)
		if player().is_on_wall_only():
			var normal := signi(roundi(player().get_wall_normal().x))
			hold(0)
			await between_ticks()
			hold(normal)
			await wait(2)
	return false


func play_wing() -> bool:
	hold(1)
	await run_to(802.0, 1)
	await stop()
	await pillar(spider_from(Vector2(804, -92)), -99.0, -85.0, true, 807.5)
	await run_and_jump_at(809.2, 1)
	await drift_to(815.2, -99)
	var second := spider_from(Vector2(810, -112))
	await until(func() -> bool: return absf(second.global_position.y / T + 119.0) < 1.5 and second.global_position.x / T < 808.5, 500)
	await run_to(814.7, -1)
	if not await mount(-119.0, 1, 807.4):
		return fail("wing: onto the second pillar")
	await run_and_jump_at(805.0, -1)
	await drift_to(799.4, -119)
	var third := spider_from(Vector2(804, -126))
	await until(func() -> bool: return absf(third.global_position.y / T + 129.0) < 1.5 and third.global_position.x / T > 805.5, 500)
	await stand_at(798.6)
	await run_and_jump_at(800.8, 1)
	if not await mount(-129.0, -1, 807.0, false):
		return fail("wing: onto the third pillar")
	await stand_at(808.0)
	hold(1)
	await run_to(809.2, 1)
	return await mount(-139.0, 1, 807.8, true, 1) or fail("wing: onto the fourth pillar")


func hound_under_the_loft(rows: float, reach: float) -> bool:
	return all_of("Hound").any(func(h: Hound) -> bool: return absf(h.global_position.y / T + 141.0) < rows and absf(h.global_position.x / T - cell().x) < reach)


## lures the hounds down through one hole and leaves them behind up the other
func play_loft() -> bool:
	await stand_at(808.5)
	await run_and_jump_at(805.6, -1)
	await drift_to(798.0, -140)
	hold(-1)
	await until(func() -> bool: return cell().x < 792.4 or hound_under_the_loft(2.5, 7.0), 120)
	hold(0)
	if not await until(func() -> bool: return hound_under_the_loft(2.5, 7.0) or hound_under_the_loft(1.6, 5.5), 150):
		return await up_the_west_hole()
	await run_and_jump_at(800.4, 1)
	await drift_to(807.0, -139)
	await run_and_jump_at(808.6, 1)
	await wall_climb(func() -> bool: return cell().y <= -145.2 and player().velocity.x < 0.0, 200)
	hold(-1)
	await until(func() -> bool: return player().is_on_floor(), 60)
	release("move_up")
	return await up_the_west_shaft()


## the hounds stay up there after a long run without a death, so he leaves them there
func up_the_west_hole() -> bool:
	await stand_at(788.0)
	if not await climb_shaft(-145.2, -1, 1):
		return fail("loft: up the west hole")
	hold(1)
	await until(func() -> bool: return player().is_on_floor(), 60)
	release("move_up")
	await stand_at(793.0)
	return await up_the_west_shaft()


func up_the_west_shaft() -> bool:
	await run_and_jump_at(790.2, -1)
	if not await wall_climb(func() -> bool: return cell().y <= -176.3 and player().velocity.x > 0.0, 500):
		return fail("loft: up the west shaft")
	hold(1)
	return await until(func() -> bool: return player().is_on_floor(), 60)


func fly_to(x: float) -> bool:
	var falling := false
	for i in 120:
		steer(x)
		await step()
		if interrupted():
			return false
		if player().velocity.y > 0.0:
			falling = true
		if falling and player().velocity.y < -400.0:
			return true
		if falling and player().is_on_floor():
			return false
	return false


## one step on the first spring, four pads in one flight
func play_springs() -> bool:
	await stand_at(792.5)
	var spider := spider_from(Vector2(786, -184))
	await until(func() -> bool: return spider.global_position.y / T < -184.2 and absf(spider.global_position.x / T - 786.2) < 0.2, 400)
	await wait(SPRING_DELAY)
	hold(1)
	await until(func() -> bool: return player().velocity.y < -400.0, 120)
	for x in [786.5, 798.5, 786.5, 798.5]:
		if not await fly_to(x):
			return fail("springs: the pad at %.0f" % x)
	return await drift_to(784.0, -216, 773, 788) or fail("springs: out on the ledge")


func stamps(x0: float, x1: float, y0: float, y1: float) -> Array:
	return all_of("Crusher").filter(func(c: Node2D) -> bool: return c.global_position.x / T > x0 and c.global_position.x / T < x1 and c.global_position.y / T > y0 and c.global_position.y / T < y1)


## runs on the backs of the stamps behind the wave
func play_wave() -> bool:
	var row := stamps(730, 773, -220, -205)
	row.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x > b.global_position.x)
	await stand_at(777.0)
	await until(func() -> bool: return row[1].state == Crusher.State.SLAM, 400)
	await until(func() -> bool: return crusher_back(row[1]) < -212.2 and row[1].state == Crusher.State.RETURN, 300)
	for i in [1, 3, 5]:
		var edge: float = 774.4 if i == 1 else row[i - 2].global_position.x / T - 1.7
		await run_and_jump_at(edge, -1)
		await drift_to(row[i].body.global_position.x / T, -216)
		if interrupted():
			return fail("wave: onto stamp %d" % i)
	await run_and_jump_at(row[5].global_position.x / T - 1.7, -1)
	return await drift_to(727.0, -216, 723, 730) or fail("wave: across")


## rides the two rows of stamps up in turn
func play_ladder() -> bool:
	var rungs := stamps(710, 724, -270, -220)
	rungs.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.y > b.global_position.y)
	await stand_at(724.7)
	for i in rungs.size():
		var rung: Crusher = rungs[i]
		var x := rung.body.global_position.x / T
		var side := 1.0 if x < 717.0 else -1.0
		var in_reach := func() -> bool: return cell().y - crusher_back(rung) < 3.6 and cell().y - crusher_back(rung) > -3.0 and rung.state in [Crusher.State.REST, Crusher.State.RETURN]
		await until(in_reach, 600)
		if i > 0:
			await run_and_jump_at(719.2 if x < 717.0 else 714.8, -int(side))
		else:
			await jump()
		for k in 60:
			steer(x + 0.8 * side)
			await step()
			release_jump_after_the_peak()
			if interrupted() or k > 3 and player().is_on_floor():
				break
		release("move_up")
		if interrupted():
			return fail("ladder: rung %d" % i)
		for k in 14:
			steer(x - 0.8 * side)
			await step()
		hold(0)
	var last: Crusher = rungs[-1]
	await until(func() -> bool: return crusher_back(last) < -258.5 and cell().y < -258.0, 400)
	await jump()
	return await drift_to(727.0, -261, 723, 731) or fail("ladder: off the top")


func play_chandeliers() -> bool:
	await run_and_jump_at(730.6, 1)
	for at in [Vector2(738, -274), Vector2(755, -280), Vector2(772, -284), Vector2(789, -288)]:
		var rope: Rope = nearest("Rope", at)
		if not await grab(rope, 90):
			return fail("chandeliers: catch the rope at %.0f" % at.x)
		if rope.held_length() < 60.0:
			await climb(rope, 100.0)
		await pump_and_let_go(rope, 1, ROPE_ANGLE)
		await until(func() -> bool: return not rope.is_in_reach(player()), 60)
	return await drift_to(804.0, -276, 799, 813) or fail("chandeliers: land on the ledge")


## the dry shaft above the water
func play_breath() -> bool:
	await stand_at(808.5)
	await climb_shaft(-304.2, 1, -1)
	hold(-1)
	await until(func() -> bool: return player().is_on_floor(), 60)
	return await stand_at(804.3)


## follows one disc west and lets it pass over each foxhole
func play_grinder() -> bool:
	var discs := all_of("RailSaw").map(func(s: Node2D) -> Node2D: return s.get_node("Blade")).filter(func(b: Node2D) -> bool: return absf(b.global_position.y / T + 304.5) < 2.0)
	discs.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x > b.global_position.x)
	var last := [0.0, 0.0]
	var going := [0.0, 0.0]
	var x := func(i: int) -> float: return discs[i].global_position.x / T
	var look := func() -> void:
		for i in 2:
			going[i] = x.call(i) - last[i]
			last[i] = x.call(i)
	look.call()
	var leave := [
		func() -> bool: return going[0] < 0.0 and x.call(0) < 798.0 and x.call(0) > 794.0,
		func() -> bool: return going[0] > 0.0 and x.call(0) > 794.0,
		func() -> bool: return going[1] < 0.0 and x.call(1) < 771.6 and x.call(0) > 781.5,
		func() -> bool: return going[1] > 0.0 and x.call(1) > 768.0]
	for i in 4:
		for n in 900:
			await step()
			look.call()
			if leave[i].call() or interrupted():
				break
		if interrupted():
			return fail("grinder: before hole %d" % i)
		if i > 0:
			var hole: float = FOXHOLES[i - 1]
			await jump()
			await drift_to(hole - 3.0, -302)
		if i < 3:
			await run_to(FOXHOLES[i] + 1.0, -1)
			hold(0)
			await until(func() -> bool: return player().is_on_floor() and cell().y > -300.0, 60)
			await stand_at(FOXHOLES[i] + 0.9)
			look.call()
	await run_to(746.0, -1)
	await stop()
	if not await climb_shaft(-313.3, -1, 1):
		return fail("grinder: up the last shaft")
	hold(1)
	return await until(func() -> bool: return player().is_on_floor(), 60)


## up between the planets, brings the last assassin to the gallery and leaves through the lens he opens
func play_eye() -> bool:
	await stand_at(774.0)
	await until(func() -> bool: return clear_run(9999.0, 1, Vector2(793, -312)), 900)
	await run_to(796.0, 1)
	await hop_past(798.4, 1, Vector2(803.0, -315), 800, 807)
	await stand_at(801.6)
	await hop_past(803.3, 1, Vector2(810.0, -319), 807, 813)
	await stand_at(811.2)
	await hop_past(808.8, -1, Vector2(801.0, -323), 797, 805)
	await hop_past(798.5, -1, Vector2(791.6, -326), 789, 794)
	await hop_past(790.4, -1, Vector2(782.4, -326), 778, 786)
	await until(func() -> bool: return clear_run(779.4, -1, Vector2(773.6, -327), 0.7), 600)
	await hop_past(779.4, -1, Vector2(773.6, -327), 771, 776)
	await rise_past(774.3, Vector2(775.9, -331), 774, 779)
	await rise_past(777.3, Vector2(779.8, -335), 777, 785)
	await hop_past(782.2, 1, Vector2(788.8, -338), 786, 792)
	await rise_past(787.4, Vector2(784.8, -342), 771, 787, 5)
	if interrupted():
		return fail("eye: up to the gallery")
	var lens := block_cells(771, 774, -349, -348)
	await stand_at(776.0)
	if not await until(func() -> bool: return blocks_left(lens) < 8, 600):
		return fail("eye: the blast opens the lens")
	hold(0)
	await wait(40)
	await stand_at(772.7)
	hold(0)
	await jump()
	await wait(4)
	hold(1)
	if not await wall_climb(func() -> bool: return cell().y <= -357.2, 400):
		return fail("eye: up the tube")
	hold(-1)
	return await until(func() -> bool: return player().is_on_floor(), 60)


func play_roof() -> bool:
	for edge in [761.4, 735.4]:
		await leap(edge, -INF, -1, 130)
		release("move_up")
	hold(-1)
	return await until(func() -> bool: return level.is_completed(), 600) or fail("roof: to the exit")
