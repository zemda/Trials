extends LevelRoute
## Level 5 "Breach"

const START_TICKS := 420
const A_TURNS := 2
const A_DEG := 35.0
const B_TURNS := 1
const B_DEG := 35.0
const FLIGHT_ROW := -111.0
const SAW_LEAD := 18
const SAW_MARGIN := 3.5
const ISLANDS := [[411.0, -110.0], [421.0, -107.0], [431.0, -104.0]]
const SPIDER_DROP := 6.0


func _init() -> void:
	super("res://levels/level05/Level05.tscn")
	leg("lockout", _lockout)
	leg("kennel", _kennel, Vector2(40.5, -12))
	leg("demolition", _demolition, Vector2(140.5, -3))
	leg("gallery", _gallery, Vector2(163.5, 16))
	leg("press", play_press, Vector2(230.5, 16))
	leg("clockwork", _clockwork, Vector2(268.5, 16))
	leg("rising", play_rising, Vector2(316.5, -18))
	leg("breach", _breach, Vector2(300.5, -45))
	leg("skyhooks", _skyhooks, Vector2(331.5, -92))
	leg("spider islands", play_spider_islands, Vector2(400.5, -112))


func _lockout() -> bool:
	await wait_at_the_start(START_TICKS)
	return await play_lockout() and await run_on_to_the_checkpoint(1)


func _kennel() -> bool:
	return await play_kennel() and await run_on_to_the_checkpoint(1)


func _demolition() -> bool:
	return await play_demolition() and await run_on_to_the_checkpoint(1)


func _gallery() -> bool:
	return await play_gallery_low() and await run_on_to_the_checkpoint(1)


func _clockwork() -> bool:
	return await play_clockwork() and await walk_to_the_checkpoint()


func _skyhooks() -> bool:
	return await play_skyhooks() and await walk_to_the_checkpoint()


func _breach() -> bool:
	return await play_breach_climb() and await play_breach_crusher()


func wisp_near(near: Vector2) -> Wisp:
	var best: Wisp = null
	for wisp: Wisp in all_of("Wisp"):
		if best == null or wisp.home.distance_to(near * T) < best.home.distance_to(near * T):
			best = wisp
	return best


func wisp_state(wisp: Wisp) -> StringName:
	return wisp.fsm.current_state.state_name if is_instance_valid(wisp) else &""


func blocks_left(cells: Array) -> int:
	var left := 0
	for block in get_tree().get_nodes_in_group("cracked_blocks"):
		if not block.is_queued_for_deletion() and Vector2i((block.global_position / T).floor()) in cells:
			left += 1
	return left


## jump pit A, hop over the Wisp's first dash on the middle floor, cross pit B, wait at the door and hop when its aim locks
func play_lockout() -> bool:
	var wisp := wisp_near(Vector2(27, -14))
	if not await run_and_jump_at(8.4, 1):
		return fail("lockout: jump pit A")
	if not await until_landed(-12, 13.0, 21.9):
		return fail("lockout: land on the middle floor")
	await stop()
	if not await until(func() -> bool: return wisp.aim_locked, 120):
		return fail("lockout: the Wisp aims at the player on the middle floor (%s)" % wisp_state(wisp))
	await jump()
	if not await until(func() -> bool: return wisp_state(wisp) in [&"RECOVER", &"RETURN"], 120):
		return fail("lockout: the first dash is spent (%s)" % wisp_state(wisp))
	if not await until_landed(-12, 13.0, 21.9, 120):
		return fail("lockout: land back on the middle floor")
	if not await run_and_jump_at(21.4, 1):
		return fail("lockout: jump pit B")
	if not await until_landed(-12, 27.0):
		return fail("lockout: land on the door ledge")
	if not await run_to(36.3, 1):
		return fail("lockout: reach the door")
	await stop()
	if not await until(func() -> bool: return wisp.aim_locked, 600):
		return fail("lockout: the Wisp aims at the player at the door (%s)" % wisp_state(wisp))
	await jump()
	var door := [Vector2i(37, -13), Vector2i(37, -14)]
	if not await until(func() -> bool: return blocks_left(door) == 0, 120):
		return fail("lockout: the dash breaks both door blocks (%d left)" % blocks_left(door))
	await until_landed(-12, 35.0, 38.0, 120)
	return await run_to(39.0, 1)


## drop past the den, take the high road over two spike pits, down the steps before the runner leaves its tunnel, rope over the chasm
func play_kennel() -> bool:
	hold(1)
	if not await until_landed(0, 56.0, 60.0, 300):
		return fail("kennel: drop to the hunting ground")
	await jump()
	if not await until_landed(-3, 60.0, 62.9, 120):
		return fail("kennel: up the first step")
	if not await run_and_jump_at(61.0, 1):
		return fail("kennel: jump to the high road")
	if not await until_landed(-6, 63.0, 67.9, 120):
		return fail("kennel: land on the high road")
	if not await run_and_jump_at(66.3, 1):
		return fail("kennel: jump the first spike pit")
	if not await until_landed(-6, 72.0, 78.9, 120):
		return fail("kennel: clear the first spike pit")
	if not await run_and_jump_at(78.3, 1):
		return fail("kennel: jump the second spike pit")
	if not await until_landed(-6, 84.0, 91.9, 120):
		return fail("kennel: clear the second spike pit")
	if not await until_landed(0, 95.0, 103.9, 200):
		return fail("kennel: down to the open ground")
	if not await run_and_jump_at(102.7, 1):
		return fail("kennel: jump at the rope")
	var rope: Rope = nearest("Rope", Vector2(108, -14))
	if not await grab(rope):
		return fail("kennel: catch the rope over the chasm")
	if not await pump_and_let_go(rope, 0, 30.0):
		return fail("kennel: let go of the rope")
	return await until_landed(-3, 116.0, 130.0, 200)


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


func demolition_floor() -> Array:
	var cells := []
	for row in [3, 4]:
		for x in range(150, 158):
			cells.append(Vector2i(x, row))
	return cells


func demolition_holes(row: int) -> Array:
	var holes := []
	for spot: Vector2i in demolition_floor():
		if spot.y == row and blocks_left([spot]) == 0:
			holes.append(spot.x)
	return holes


## drop into the pit, let the Assassin blow the cracked floor open, steer over the hole
func play_demolition() -> bool:
	var floor_blocks := demolition_floor()
	if not await run_to(149.5, 1, 300):
		return fail("demolition: run to the pit")
	if not await until_landed(3, 150.0, 162.0, 120):
		return fail("demolition: drop onto the cracked floor")
	await stop()
	if not await until(func() -> bool: return blocks_left(floor_blocks) < floor_blocks.size(), 600):
		return fail("demolition: the Assassin blows the floor open")
	return await fall_through_the_hole() or fail("demolition: fall through the hole into the gallery")


func pit_assassin() -> Assasin:
	for enemy: Node2D in all_of("Assasin"):
		if enemy.global_position.x > 149.0 * T and enemy.global_position.x < 163.0 * T:
			return enemy
	return null


## walks toward the middle of the hole whenever the player stands, until the gallery floor below
func fall_through_the_hole(max_frames := 400) -> bool:
	var holes := demolition_holes(4)
	if holes.is_empty():
		holes = demolition_holes(3)
	if holes.is_empty():
		return false
	var centre: float = (holes.min() + holes.max() + 1) / 2.0
	var walk := func() -> bool:
		if player().is_on_floor() and not player()._is_in_knockback:
			hold(1 if cell().x < centre - 0.3 else (-1 if cell().x > centre + 0.3 else 0))
		return landed_on(16, 149.0, 164.0)
	return await until(walk, max_frames)


## waits at wait_x until the crusher is lifting again with head room left, then runs under it to beyond_x
func pass_under(crusher: Crusher, wait_x: float, beyond_x: float) -> bool:
	if not await run_to(wait_x, 1):
		return false
	await stop()
	var open := func() -> bool: return crusher.state == Crusher.State.RETURN and crusher.travel < 44.0
	if not await until(open, 400):
		return fail("the crusher at %.0f lifts (%d)" % [crusher.global_position.x / T, crusher.state])
	return await run_to(beyond_x, 1)


## the low road: two spike pits under the stalactites, then wait out both crushers
func play_gallery_low() -> bool:
	if not await run_and_jump_at(165.8, 1):
		return fail("gallery: jump the first pit")
	if not await until_landed(16, 172.0, 182.0, 120):
		return fail("gallery: clear the first pit")
	if not await run_and_jump_at(181.6, 1):
		return fail("gallery: jump the spring and its pit")
	if not await until_landed(16, 190.0, 197.0, 120):
		return fail("gallery: clear the spring pit")
	if not await pass_under(nearest("Crusher", Vector2(200, 10)), 196.0, 203.0):
		return fail("gallery: under the first crusher")
	if not await pass_under(nearest("Crusher", Vector2(211, 10)), 207.0, 214.0):
		return fail("gallery: under the second crusher")
	return await run_to(229.0, 1)


func crushers_between(min_x: float, max_x: float) -> Array:
	var found := all_of("Crusher").filter(func(n: Node2D) -> bool: return n.global_position.x / T >= min_x and n.global_position.x / T <= max_x)
	found.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	return found


func crusher_top(crusher: Crusher) -> float:
	return crusher.global_position.y + crusher.travel - crusher.pixel_size().y / 2.0


## hop from crusher to crusher while each one is resting or lifting and its back is not above reach
func play_press() -> bool:
	if not await run_to(236.0, 1):
		return false
	await stop(20)
	var edge := 236.3
	for crusher: Crusher in crushers_between(236.0, 266.0):
		var x: float = crusher.global_position.x / T
		var ready_to_hop := func() -> bool:
			return crusher.state in [Crusher.State.REST, Crusher.State.RETURN, Crusher.State.IDLE] \
					and crusher.state_ticks() > 2 and crusher_top(crusher) >= player().global_position.y + 3.0 - 48.0 \
					and player().is_on_floor()
		if not await until(ready_to_hop, 600):
			return fail("press: the crusher at %.0f comes within reach" % x)
		if not await run_to(edge, 1, 60) or not await hop_to(x):
			return fail("press: hop onto the crusher at %.0f" % x)
		edge = x + crusher.size.x / 2.0 - 0.4
	var ledge_ready := func() -> bool: return player().global_position.y + 3.0 - 256.0 > -44.0 and player().is_on_floor()
	if not await until(ledge_ready, 600):
		return false
	if not await run_to(edge, 1, 60) or not await hop_to(268.0):
		return fail("press: hop to the far ledge")
	return landed_on(16, 266.0, 271.0) or fail("press: stand on the far ledge")


## the blade is on the far half of its gap and swinging back, so it passes under the jump
func blade_coming(pendulum: Pendulum) -> bool:
	var ball := pendulum.ball_position()
	var later := pendulum.global_position + Vector2(sin(pendulum.angle_at(pendulum._tick + 6.0)), cos(pendulum.angle_at(pendulum._tick + 6.0))) * pendulum.length
	return ball.x > pendulum.global_position.x + 30.0 and later.x < ball.x


func saw_heading(saw: RailSaw) -> float:
	return saw.point_at_distance(saw.distance_at(saw._tick + 4.0)).x - saw.point_at_distance(saw.distance_at(float(saw._tick))).x


## ledge to pillar to pillar, jumping each gap as its blade swings back, then up the tower spring past the saw
func play_clockwork() -> bool:
	var stops := [[268.0, 270.4, 278.5, 273], [276.8, 281.4, 289.5, 284], [287.8, 292.4, 301.0, 295]]
	for hop in stops:
		if not await run_to(hop[0], signi(roundi(hop[0] - cell().x)) if absf(hop[0] - cell().x) > 0.2 else 1, 120):
			return fail("clockwork: get set at %.1f" % hop[0])
		await stop(4)
		var blade: Pendulum = nearest("Pendulum", Vector2(hop[3], 10))
		if not await until(func() -> bool: return blade_coming(blade), 400):
			return fail("clockwork: the blade at %d swings back" % hop[3])
		if not await run_to(hop[1], 1, 60) or not await hop_to(hop[2]):
			return fail("clockwork: jump the gap at %d" % hop[3])
	if not landed_on(16, 298.0, 312.0):
		return fail("clockwork: land on the far ledge")
	if not await run_to(309.0, 1):
		return false
	await stop(4)
	var saw: RailSaw = nearest("RailSaw", Vector2(309, -1))
	if not await until(func() -> bool: return saw.blade_position().x < 306.9 * T and saw_heading(saw) < 0.0, 400):
		return fail("tower: the saw sweeps away")
	hold(1)
	if not await until(func() -> bool: return player().velocity.y < -600.0, 60):
		return fail("tower: the long spring launches")
	if not await until(func() -> bool: return player().global_position.y + 3.0 < -18.0 * T - 4.0, 120):
		return fail("tower: rise above the flood ledge")
	hold(0)
	return await until_landed(-18, 312.5, 318.4, 200) or fail("tower: land at the flood checkpoint")


## walks onto the spring at spring_x, then steers the flight onto row target_row near target_x
func spring_hop(spring_x: float, target_x: float, target_row: float, max_frames := 200) -> bool:
	hold(signi(roundi((spring_x + 0.5 - cell().x) * 4.0)))
	if not await until(func() -> bool: return player().velocity.y < -400.0, 120):
		return fail("the spring at %.0f launches the player" % spring_x)
	for i in max_frames:
		steer(target_x, 3.0)
		await step()
		if interrupted():
			return false
		if i > 5 and player().is_on_floor():
			hold(0)
			return landed_on(target_row, target_x - 5.0, target_x + 5.0) or fail("land on row %.0f near %.0f" % [target_row, target_x])
	return false


## three tilted springs up the shaft, the first timed past the saw, then left along the corridor
func play_rising() -> bool:
	var saw: RailSaw = nearest("RailSaw", Vector2(320, -30))
	if not await until(func() -> bool: return saw.blade_position().x < 317.0 * T and saw_heading(saw) < 0.0, 400):
		return fail("rising: the saw sweeps away")
	if not await spring_hop(319.0, 330.5, -27):
		return fail("rising: first spring")
	if not await spring_hop(333.0, 321.5, -36):
		return fail("rising: second spring")
	if not await spring_hop(318.0, 331.0, -45):
		return fail("rising: third spring")
	if not await run_and_jump_at(325.6, -1):
		return fail("rising: jump the gap")
	if not await until_landed(-45, 312.0, 317.9, 120):
		return fail("rising: clear the gap")
	if not await run_and_jump_at(312.6, -1):
		return fail("rising: jump the spikes")
	if not await until_landed(-45, 296.0, 307.9, 120):
		return fail("rising: clear the spikes")
	return await run_to(300.5, -1)


## four tilted springs up past the Wisp to the top corridor
func play_breach_climb() -> bool:
	var hops := [[298.0, 308.5, -54], [311.0, 299.5, -63], [297.0, 308.5, -72], [311.0, 300.0, -81]]
	for hop in hops:
		if not await spring_hop(hop[0], hop[1], hop[2]):
			return fail("breach: spring at %.0f" % hop[0])
	return true


## jump the hole, pass under the crusher so it slams, back off and wait until it rests on the floor
func bait_the_crusher() -> Crusher:
	if not await run_and_jump_at(304.6, 1):
		fail("breach: jump the hole")
		return null
	if not await until_landed(-81, 313.0, 315.7, 120):
		fail("breach: clear the hole")
		return null
	if not await run_to(315.6, 1) or not await hop_to(322.0):
		fail("breach: hop over the tilted spring")
		return null
	if not await until_landed(-81, 319.5, 325.5, 120):
		fail("breach: land past the tilted spring")
		return null
	var crusher: Crusher = nearest("Crusher", Vector2(327, -92))
	if not await run_to(326.0, 1):
		return null
	hold(-1)
	if not await until(func() -> bool: return cell().x < 324.6, 60):
		return null
	await stop()
	if not await until(func() -> bool: return crusher.state == Crusher.State.REST, 120):
		fail("breach: the crusher slams down (%d)" % crusher.state)
		return null
	return crusher


## hop on the resting crusher's back and ride it up to the ledge
func play_breach_crusher() -> bool:
	var crusher := await bait_the_crusher()
	if crusher == null:
		return false
	if not await hop_to(327.5):
		return fail("breach: hop onto the crusher")
	if not await until(func() -> bool: return crusher.state == Crusher.State.IDLE and crusher.state_ticks() > 2, 400):
		return fail("breach: ride the crusher to the top (%d)" % crusher.state)
	hold(1)
	if not await until(func() -> bool: return landed_on(-92, 330.0, 334.0), 120):
		return fail("breach: step onto the ledge")
	await stop()
	return true


func saw_clear(saw: RailSaw) -> bool:
	var later := saw.point_at_distance(saw.distance_at(saw._tick + SAW_LEAD)) / T
	return absf(later.y - FLIGHT_ROW) > SAW_MARGIN


## onto the long rope, pump, let go when the saw is out of the flight, catch the second rope, swing onto the landing
func play_skyhooks() -> bool:
	var rope_a: Rope = nearest("Rope", Vector2(343, -115))
	var rope_b: Rope = nearest("Rope", Vector2(372, -125))
	var saw: RailSaw = nearest("RailSaw", Vector2(364, -107))
	if not await run_and_jump_at(334.4, 1):
		return fail("skyhooks: jump at the first rope")
	if not await grab(rope_a):
		return fail("skyhooks: catch the first rope")
	if not await pump_and_let_go(rope_a, A_TURNS, A_DEG, 1, 900, saw_clear.bind(saw)):
		return fail("skyhooks: let go of the first rope")
	if not await until(func() -> bool: return not rope_a.is_in_reach(player()), 60):
		return fail("skyhooks: leave the first rope")
	if not await grab(rope_b):
		return fail("skyhooks: catch the second rope")
	if not await pump_and_let_go(rope_b, B_TURNS, B_DEG):
		return fail("skyhooks: let go of the second rope")
	if not await until_landed(-112, 395.0, 406.9, 200):
		return fail("skyhooks: land on the platform")
	hold(-1)
	await until(func() -> bool: return absf(player().velocity.x) < 1.0 or cell().x < 401.0, 60)
	await stop()
	return true


func spider_near(near: Vector2) -> Spider:
	return nearest("Spider", near)


func gone_over_the_edge(spider: Spider, island: Array) -> bool:
	return spider.global_position.x > (island[0] + 5.0) * T and spider.global_position.y > island[1] * T + SPIDER_DROP


## leap island to island right after the next island's spider has gone over its far edge
func play_spider_islands() -> bool:
	var edge := 406.4
	for island: Array in ISLANDS:
		var spider := spider_near(Vector2(island[0] + 2.0, island[1] + 1.0))
		if not await until(gone_over_the_edge.bind(spider, island), 400):
			return fail("spider islands: the spider at %.0f goes under" % island[0])
		if not await run_to(edge, 1) or not await hop_to(island[0] + 1.5):
			return fail("spider islands: leap to %.0f" % island[0])
		if not landed_on(island[1], island[0], island[0] + 4.9):
			return fail("spider islands: land on the island at %.0f" % island[0])
		edge = island[0] + 4.4
	if not await run_to(edge, 1) or not await hop_to(444.0):
		return fail("spider islands: leap to the exit platform")
	return await run_on_to_the_checkpoint(1, 200)
