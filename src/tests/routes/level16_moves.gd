extends LevelRoute
## What Level 16 asks of the player: warding a bolt back at its quiller and baiting bolts into a wall to climb them.

const WARD_RANGE := 56.0
const BAIT_LEAD := 15
const MISS_DISTANCE := 20.0
const CHEST := Vector2(0.0, -16.0)
const CRUSHER_HEADROOM := 14.0
const PEG_LOWEST := 1.8
const PEG_HIGHEST := 4.3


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
	var aiming := archer.sprite.animation == &"aim"
	var began := -1
	for i in 600:
		var now := archer.sprite.animation == &"aim"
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
	if not await until(func() -> bool: return archer.sprite.animation == &"aim", 40):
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
