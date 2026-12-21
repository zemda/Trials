extends LevelRoute
## What Level 16 asks of the player: warding a bolt back at its quiller and baiting bolts into a wall to climb them.

const WARD_RANGE := 56.0
const BAIT_LEAD := 15
const MISS_DISTANCE := 20.0
const CHEST := Vector2(0.0, -16.0)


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
