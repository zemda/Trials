extends LevelRoute
## What Level 16 asks of the player: warding a bolt back at its quiller and baiting bolts into a wall to climb them.

const WARD_RANGE := 56.0
const BAIT_LEAD := 15
const MISS_DISTANCE := 20.0
const CHEST := Vector2(0.0, -16.0)
const CRUSHER_HEADROOM := 14.0
const PEG_LOWEST := 1.8
const PEG_HIGHEST := 4.3
const HOP_RANGE := 64.0


func ward() -> void:
	press("ward")
	await step()
	release("ward")
	await step()


func bolts() -> Array[Bolt]:
	var found: Array[Bolt] = []
	for node in all_of("Bolt"):
		found.append(node as Bolt)
	return found


func quiller_near(cell_at: Vector2) -> Quiller:
	return nearest("Quiller", cell_at) as Quiller


func flying_shots() -> Array[Projectile]:
	var found: Array[Projectile] = []
	for node in all_of("Projectile"):
		var shot := node as Projectile
		if not shot.reflected and not (shot is Bolt and (shot as Bolt).is_stuck()):
			found.append(shot)
	return found


## waits for a shot on its way and raises the ward once it is within range of the player's chest
func ward_the_bolt(range_px := WARD_RANGE) -> bool:
	if not await until(func() -> bool: return is_shot_close(range_px), 400):
		return fail("no bolt to ward")
	await ward()
	return true


## holds jump through the fall, warding what comes; `until` would let it go again after the peak
func glide_until(done: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		press("move_up")
		if done.call():
			break
		if is_shot_close():
			await ward()
		else:
			await step()
		if interrupted():
			break
	release("move_up")
	return done.call()


## like `until`, raising the ward for any shot about to arrive
func until_warding(done: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if done.call():
			return true
		if is_shot_close():
			await ward()
		else:
			await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
	return done.call()


## a shot that is near and on course to hit the player; one that passes by is left alone
## steer_to that raises the ward for any shot about to hit on the way down
func steer_warding(target_x: float, row: float, min_x: float, max_x: float, max_frames := 150) -> bool:
	for i in max_frames:
		steer(target_x)
		if is_shot_close():
			await ward()
		else:
			await step()
		if interrupted() or (i > 3 and player().is_on_floor()):
			break
	hold(0)
	return landed_on(row, min_x, max_x)


func is_shot_close(range_px := WARD_RANGE) -> bool:
	var chest := player().global_position + CHEST
	return flying_shots().any(func(shot: Projectile) -> bool:
		var to_player := chest - shot.global_position
		return to_player.length() < range_px and absf(to_player.cross(shot.velocity.normalized())) < MISS_DISTANCE and to_player.dot(shot.velocity) > 0.0)


## jumps `lead` ticks into one of the quiller's aims it has seen begin, so it locks on the player in the air, and waits for the bolt to stick; wards what is already on its way
func bait_a_peg(archer: Quiller, lead: int) -> Bolt:
	var aiming := archer.is_aiming()
	var began := -1
	for i in 600:
		var now := archer.is_aiming()
		if now and not aiming:
			began = Engine.get_physics_frames()
		aiming = now
		if began >= 0 and Engine.get_physics_frames() - began >= lead:
			break
		if is_shot_close():
			await ward()
		else:
			await step()
		if interrupted():
			return null
	if began < 0:
		fail("the quiller does not aim")
		return null
	var older := bolts()
	await jump()
	var stuck: Array[Bolt] = []
	await until_warding(func() -> bool:
		stuck.assign(bolts().filter(func(bolt: Bolt) -> bool: return bolt.is_stuck() and bolt not in older))
		return not stuck.is_empty(), 200)
	return stuck[0] if not stuck.is_empty() else null


func bait_a_reachable_peg(archer: Quiller, lead: int) -> bool:
	var row := cell().y
	var peg := await bait_a_peg(archer, lead)
	return peg != null and peg_row(peg) <= row - PEG_LOWEST and peg_row(peg) >= row - PEG_HIGHEST


## baits pegs and climbs them until standing above top_row, baiting again when a peg comes too low
func climb_on_pegs(archer: Quiller, wall_stand: float, top_row: float, lead: int) -> bool:
	var row := cell().y
	while row > top_row:
		var peg := await bait_a_peg(archer, lead)
		if peg == null:
			return fail("no peg")
		if peg_row(peg) > row - PEG_LOWEST:
			continue
		if not await climb_to(peg, wall_stand):
			return fail("missed a peg")
		row = cell().y
	return true


## once down again, hops up toward the peg, off any lower one in the way
func climb_to(peg: Bolt, wall_stand: float) -> bool:
	var row := peg_row(peg)
	for hop in 3:
		await until_warding(func() -> bool: return player().is_on_floor(), 90)
		if cell().y < row + 0.5:
			return true
		await stand_at(wall_stand)
		await jump()
		hold(1)
		await until_warding(func() -> bool: return player().is_on_floor() and player().velocity.y >= 0.0, 60)
	return cell().y < row + 0.5


func peg_row(peg: Bolt) -> float:
	return peg.get_node("Peg/CollisionShape2D").global_position.y / T


func recall() -> void:
	press(AbilityInputs.RECALL)
	await step()
	release(AbilityInputs.RECALL)


func recalled() -> bool:
	var blink := func() -> bool: return player().fsm.current_state.state_name == &"RECALL"
	if not await until(blink, 6):
		return fail("the recall did not start")
	return await until(func() -> bool: return not blink.call(), 30)


func wind_near(cell_at: Vector2) -> WindZone:
	return nearest("WindZone", cell_at) as WindZone


func blowing(zone: WindZone) -> bool:
	return absf(zone.signed_envelope(Engine.get_physics_frames())) > 0.01


## waits for the wind to start (true) or die down (false) and `delay` ticks more, warding what comes
func wind_turns(zone: WindZone, on: bool, delay: int) -> void:
	await until_warding(func() -> bool: return blowing(zone) != on, 600)
	await until_warding(func() -> bool: return blowing(zone) == on, 600)
	await until_warding(func() -> bool: return false, delay)


func crusher_near(cell_at: Vector2) -> Crusher:
	return nearest("Crusher", cell_at) as Crusher


func passable(crusher: Crusher) -> bool:
	return crusher.state == Crusher.State.IDLE or crusher.state == Crusher.State.RETURN and crusher.travel < CRUSHER_HEADROOM


func dash(direction: int) -> void:
	hold(direction)
	press("dash")
	await step()
	release("dash")


func dash_up() -> void:
	hold(0)
	press("move_up")
	press("dash")
	await step()
	release("dash")


## waits at wait_x for the crusher to lift and runs under it to beyond_x
func pass_crusher(wait_x: float, beyond_x: float, crusher: Crusher) -> bool:
	if not await stand_warding(wait_x):
		return false
	if not await until_warding(func() -> bool: return crusher.state == Crusher.State.SLAM, 400):
		return fail("the crusher at %.0f does not slam" % (crusher.global_position.x / T))
	if not await until_warding(func() -> bool: return passable(crusher), 200):
		return fail("the crusher at %.0f stays down" % (crusher.global_position.x / T))
	hold(1)
	return await until_warding(func() -> bool: return cell().x >= beyond_x, 120)


## waits at wait_x until the first of a pair starts to lift, `delay` ticks more, then dashes under both to beyond_x
func dash_under_pair(wait_x: float, beyond_x: float, first: Crusher, delay: int) -> bool:
	if not await stand_warding(wait_x):
		return false
	if not await until_warding(func() -> bool: return first.state == Crusher.State.SLAM, 400):
		return fail("the crusher at %.0f does not slam" % (first.global_position.x / T))
	if not await until_warding(func() -> bool: return first.state == Crusher.State.RETURN, 200):
		return fail("the crusher at %.0f stays down" % (first.global_position.x / T))
	await until_warding(func() -> bool: return false, delay)
	await dash(1)
	hold(1)
	return await until_warding(func() -> bool: return cell().x >= beyond_x, 120)


## stand_at that raises the ward for any shot about to arrive
func stand_warding(cell_x: float) -> bool:
	for attempt in 4:
		if absf(cell().x - cell_x) < 0.15 and player().is_on_floor() and absf(player().velocity.x) < 1.0:
			return true
		var direction := 1 if cell_x > cell().x else -1
		var friction := player().movement_data.friction
		hold(direction)
		await until_warding(func() -> bool:
			var vx := player().velocity.x
			return (cell().x + vx * absf(vx) / (2.0 * friction) / T - cell_x) * direction >= -0.05, 300)
		hold(0)
		await until_warding(func() -> bool: return player().is_on_floor() and absf(player().velocity.x) < 1.0, 60)
	return absf(cell().x - cell_x) < 0.3


## hops up onto the ledge whose top is `row` near target_x, rising clear of its edge first, warding on the way
func hop_warding(target_x: float, row: float) -> bool:
	await jump()
	for i in 120:
		if cell().y < row + 2.9 or player().velocity.y > 0.0:
			steer(target_x)
		if is_shot_close():
			await ward()
		else:
			await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			break
	hold(0)
	return landed_on(row)


## runs off the edge into the sight of the quiller, snaps back `delay` ticks after its aim locks and waits for the bolt to stick
func bait_by_recall(archer: Quiller, edge_x: float, delay: int) -> Bolt:
	var older := bolts()
	if not await run_and_jump_at(edge_x, 1):
		return null
	if not await until(func() -> bool: return archer.is_aiming(), 40):
		fail("the quiller does not aim")
		return null
	var began := Engine.get_physics_frames()
	var locked := archer.ticks_of(archer.aim_time - archer.lock_time)
	await until(func() -> bool: return Engine.get_physics_frames() - began >= locked + delay, 60)
	release("move_up")
	hold(0)
	await recall()
	if not await recalled():
		return null
	var stuck: Array[Bolt] = []
	await until_warding(func() -> bool:
		stuck.assign(bolts().filter(func(bolt: Bolt) -> bool: return bolt.is_stuck() and bolt not in older))
		return not stuck.is_empty(), 120)
	return stuck[0] if not stuck.is_empty() else null


## hops over the next bolt so it flies on into `beyond`, true once the block there is gone
func let_one_pass(archer_at: Vector2, stand_x: float, beyond: Vector2) -> bool:
	var block := nearest("CrackedBlock", beyond).get_instance_id()
	var broken := func() -> bool: return not is_instance_id_valid(block)
	if not await stand_at(stand_x):
		return false
	for i in 4:
		var near := func() -> bool: return is_shot_close(HOP_RANGE)
		if not await until(near, 400):
			return fail("no bolt from the quiller at %s" % archer_at)
		await jump()
		await until(func() -> bool: return player().is_on_floor(), 90)
		if await until(broken, 40):
			return true
		if interrupted() or not await stand_at(stand_x):
			return false
	return fail("the block at %s is whole" % beyond)


## jumps `lead` ticks into an aim, so it locks on him in the air and the bolt flies high
func jump_into_the_aim(archer: Quiller, block: int, lead: int) -> bool:
	if not await until(func() -> bool: return not archer.is_aiming(), 200) or not await until(archer.is_aiming, 400):
		return false
	await wait(lead)
	await jump()
	var broke := await until(func() -> bool: return not is_instance_id_valid(block), 120)
	await until(func() -> bool: return player().is_on_floor(), 90)
	return broke


## wards what comes until the bell rings
func answer(bell_at: Vector2) -> bool:
	var bell := nearest("SwitchTarget", bell_at) as SwitchTarget
	return await until_warding(bell.is_on, 900) or fail("the bell at %s is silent" % bell_at)


func passage(gate_at: Vector2) -> bool:
	var gate := nearest("SwitchBarrier", gate_at) as SwitchBarrier
	return await until_warding(gate.is_open, 300) or fail("the gate at %s is shut" % gate_at)


## a jump with a dash up at its top, then over the edge to `side`
func climb_by_dash(side: int, row: float, min_x: float, max_x: float) -> bool:
	hold(0)
	await jump()
	await until(func() -> bool: return player().velocity.y >= -20.0, 60)
	await dash_up()
	await until(func() -> bool: return cell().y < row - 0.2, 30)
	hold(side)
	var middle := clampf(cell().x + side * 1.2, min_x + 0.5, max_x - 0.5)
	release("move_up")
	for i in 150:
		steer(middle)
		await step()
		if interrupted() or (i > 3 and player().is_on_floor()):
			break
	hold(0)
	return landed_on(row, min_x, max_x) or fail("missed the ledge at row %d" % row)


func hop_at_the_shot(archer: Quiller) -> bool:
	if not await until(func() -> bool: return not archer.is_locked(), 200) or not await until(archer.is_locked, 400):
		return fail("the quiller does not aim")
	if not await until(func() -> bool: return is_shot_close(HOP_RANGE), 90):
		return fail("the shot does not come")
	await jump()
	await until(func() -> bool: return player().is_on_floor(), 90)
	release("move_up")
	return true


## the column of the first cracked block missing from a row, -1 if it is whole
func gap_in(row: int, from_x: int, to_x: int) -> int:
	for x in range(from_x, to_x + 1):
		var at := Vector2(x + 0.5, row + 0.5) * T
		if nearest("CrackedBlock", at / T).global_position.distance_to(at) > 4.0:
			return x
	return -1


## lets shots pass until one has broken a cell of the floor under him
func burn_a_cell(archer_at: Vector2, row: int, from_x: int, to_x: int) -> int:
	var archer := quiller_near(archer_at)
	for i in 4:
		if gap_in(row, from_x, to_x) >= 0:
			break
		if not await hop_at_the_shot(archer):
			return -1
		await until(func() -> bool: return gap_in(row, from_x, to_x) >= 0, 40)
	return gap_in(row, from_x, to_x)


func fired(archer: Quiller) -> bool:
	if not await until(archer.is_locked, 400) or not await until(func() -> bool: return not archer.is_aiming(), 40):
		return fail("the quiller does not shoot")
	return true


func fresh_draw(archer: Quiller) -> bool:
	if not await until(func() -> bool: return not archer.is_aiming(), 100) or not await until(archer.is_aiming, 300):
		return fail("the quiller does not draw")
	return true


func tap_jump(ticks: int) -> void:
	press("move_up")
	await wait(ticks)
	release("move_up")


func stuck_in(wall_x: float) -> bool:
	return bolts().any(func(bolt: Bolt) -> bool: return bolt.is_stuck() and absf(bolt.global_position.x / T - wall_x) < 1.5)


func when_stuck_in(wall_x: float, ticks := 8) -> bool:
	if not await until(func() -> bool: return stuck_in(wall_x), 260):
		return fail("no shot in the wall at %d" % roundi(wall_x))
	await wait(ticks)
	return true


func onto_the_step(face: float, target: float, row: float) -> bool:
	if not await run_to(face - 0.5, 1):
		return false
	await wait(6)
	await tap_jump(8)
	if not await run_to(face + 0.2, 1) or not await steer_to(target, row, face, face + 3.0):
		return fail("did not get onto the step at %d" % roundi(face))
	return await stand_at(target)


## jumps again off the wall he reaches next and leans the other way
func kick_off_the_next_wall(lean: int) -> bool:
	await wait(8)
	if not await until(player().is_on_wall_only, 120):
		return fail("no wall to kick off %s" % where())
	release("move_up")
	await step()
	press("move_up")
	await wait(2)
	hold(lean)
	return true


## hops over the shots of `kept`, so they fly on, and sends the others back
func let_through(kept: Quiller, done: Callable, max_frames := 1800) -> bool:
	for i in max_frames:
		if done.call():
			release("move_up")
			return true
		var his := is_shot_close(HOP_RANGE) and flying_shots().any(func(shot: Projectile) -> bool:
			return shot.shooter_position.distance_to(kept.global_position) < 2.0 * T)
		if his and player().is_on_floor():
			await jump()
		elif not his and is_shot_close():
			await ward()
		else:
			await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
	return false


## jumps at from_x holding for up_ticks, with a dash after the jump if asked, and lands
func leap(from_x: float, up_ticks: int, dash_after := -1) -> bool:
	if not await run_to(from_x, 1):
		return false
	await tap_jump(up_ticks)
	if dash_after >= 0:
		await wait(dash_after)
		await dash(1)
	await wait(6)
	return await until(player().is_on_floor, 90) and not interrupted() or fail("did not land after %.0f" % from_x)


## answers until the bell changes, the bars of a lock turn on every ring
func ring(bell_at: Vector2) -> bool:
	var bell := nearest("SwitchTarget", bell_at) as SwitchTarget
	var was := bell.is_on()
	return await until_warding(func() -> bool: return bell.is_on() != was, 900) \
			or fail("the bell at %s is silent" % bell_at)


## edges over a gap one cell wide until he falls through it
func drop_through(x: float, row: float) -> bool:
	if absf(cell().x - x) > 1.0 and not await run_to(x + signf(cell().x - x)):
		return false
	for i in 600:
		if cell().y > row + 0.3:
			hold(0)
			return true
		var off := (x - cell().x) * T
		hold(signi(int(off)) if i % 2 == 0 and absf(off) >= 1.0 else 0)
		await step()
		if interrupted():
			return false
	return fail("did not fall through at %.1f" % x)
