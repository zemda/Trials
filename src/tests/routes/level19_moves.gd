extends LevelRoute
## What Level 19 asks of the player: jumps that are also the shade's jumps, crushers on both sides and the veil.


func dash(x: int) -> void:
	hold(x)
	press("dash")
	await step()
	release("dash")


func crusher_at(cell_x: float, cell_y: float) -> Crusher:
	return nearest("Crusher", Vector2(cell_x, cell_y)) as Crusher


func after_slam(crusher: Crusher) -> Callable:
	return func() -> bool: return crusher.state == Crusher.State.REST


func bite(rail: RailHook) -> Vector2:
	return rail.hook_point().get_node("CollisionShape2D").global_position + Vector2(0, 2.5)


func play_plate_hall(jump_delay := 0) -> bool:
	var first := crusher_at(24.0, 120.0)
	var second := crusher_at(18.0, 120.0)
	if not await stand_at(6.4):
		return false
	if not await until(after_slam(first), 400):
		return fail("the first crusher never lifts")
	await wait(jump_delay)
	hold(1)
	await jump()
	if not await land_beyond(128.0, 11.0, 13.0):
		return false
	await stop()
	await wait(30)
	if not await until(after_slam(second), 400):
		return fail("the second crusher never lifts")
	hold(1)
	return await until(func() -> bool: return cell().y > 130.0, 120) or fail("blocked at the gate %s" % where())


## the crusher has just come back up and has its idle stretch ahead
func window_of(crusher: Crusher) -> bool:
	if not await until(func() -> bool: return crusher.state != Crusher.State.IDLE, 300):
		return fail("the crusher never slams")
	return await until(func() -> bool: return crusher.state == Crusher.State.IDLE, 300) or fail("the crusher never lifts")


func play_veil_hall(delay := 0) -> bool:
	var big := crusher_at(9.0, 155.0)
	await stop()
	if not await window_of(big):
		return false
	await wait(delay)
	if not await run_to(27.2, -1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await dash(-1)
	if not await until_landed(161.0, 17.0, 19.0, 120):
		return fail("missed the first ledge %s" % where())
	await stop()
	if not await window_of(big):
		return false
	hold(1)
	await wait(5)
	if not await hop_to(21.8) or not landed_on(165.0, 21.0, 22.6):
		return fail("missed the second ledge %s" % where())
	await stop()
	if not await window_of(big):
		return false
	hold(1)
	if not await hop_to(25.8) or not landed_on(169.0, 25.0, 30.0):
		return fail("missed the floor %s" % where())
	hold(1)
	return await until(func() -> bool: return cell().y > 172.0, 120) or fail("blocked on the way to the hole %s" % where())


func slam() -> void:
	press("slam")
	await step()
	release("slam")


func play_spring_wall(slam_delay := 0) -> bool:
	if not await run_to(18.4, 1):
		return false
	await jump()
	for i in 90:
		steer(20.5, 3.0)
		await step()
		if player().velocity.y > 0.0:
			break
	hold(0)
	release("move_up")
	await wait(slam_delay)
	await slam()
	hold(1)
	if not await until(func() -> bool: return cell().x > 24.8 and player().velocity.y > 0.0, 200):
		return fail("the launch did not clear the wall %s" % where())
	return await until(func() -> bool: return cell().y > 157.0, 200) or fail("blocked on the way to the hole %s" % where())


## holds jump through the fall, `until` would let it go again after the peak
func glide_until(done: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		press("move_up")
		if done.call():
			break
		await step()
		if interrupted():
			break
	release("move_up")
	return done.call()


func walk_to_the_exit() -> bool:
	if level.is_completed():
		return true
	hold(-1)
	return await until(func() -> bool: return level.is_completed(), 120) or fail("missed the exit %s" % where())




## runs on in the air to the far side and keeps running until standing on `row`
func land_beyond(row: float, min_x: float, max_x: float) -> bool:
	return await until_landed(row, min_x, max_x, 120) or fail("landed off the ledge %s" % where())


## a jump held for `held` ticks, shorter is lower
func hop(held: int) -> void:
	press("move_up")
	await wait(held)
	release("move_up")


func play_nave_crusher(delay := 0) -> bool:
	var crusher := crusher_at(11.0, 2.0)
	if not await stand_at(8.0):
		return false
	if not await window_of(crusher):
		return false
	await wait(delay)
	return await run_to(12.5, 1)


## the shade walks under the glass into spikes hung from it, so you are in the air over them
func play_nave_jump(at := 13.5) -> bool:
	if not await run_to(at, 1):
		return false
	await jump()
	return await until_landed(9.0, 20.0, 26.0, 120) or fail("the jump over the shade's spikes %s" % where())


func saw_x(saw: RailSaw) -> float:
	return saw.blade_position().x / T


## follows the shade's saw from behind and jumps it while it heads the same way
func play_saw(lead := 2.6) -> bool:
	var saw: RailSaw = nearest("RailSaw", Vector2(29.0, 11.5))
	if not await stand_at(22.5):
		return false
	var heading := [saw_x(saw)]
	var turned := func() -> bool:
		var x := saw_x(saw)
		var right: bool = x > heading[0]
		heading[0] = x
		return right and x < 26.5
	if not await until(turned, 400):
		return fail("the saw never turns %s" % where())
	hold(1)
	if not await until(func() -> bool: return cell().x >= saw_x(saw) - lead, 120):
		return fail("never caught up with the saw %s" % where())
	await jump()
	return await until_landed(9.0, 30.0, 38.0, 120) or fail("came down on the saw's track %s" % where())


## a jump held for `held` ticks while steering for target_x, until standing again
func hop_held(held: int, target_x: float, max_frames := 120) -> bool:
	press("move_up")
	for i in max_frames:
		if i == held:
			release("move_up")
		steer(target_x)
		await step()
		if interrupted():
			release("move_up")
			return false
		if i > 3 and player().is_on_floor():
			break
	release("move_up")
	hold(0)
	return player().is_on_floor()


## a balustrade on the glass over spikes under the shade: a hop clears it, a full jump drops the shade on them
func play_high_glass(held := 6) -> bool:
	if not await run_to(37.4, 1):
		return false
	return await hop_held(held, 46.0) and landed_on(9.0, 42.0, 50.0) or fail("the hop over the balustrade %s" % where())


func play_nave_crushers(delay := 0) -> bool:
	var first := crusher_at(56.0, 2.0)
	if not await stand_at(53.0):
		return false
	if not await window_of(first):
		return false
	await wait(delay)
	return await run_to(61.0, 1)


## glides down the bell shaft, away from the spikes on its walls and the mirror of the shade's
func play_bell_shaft() -> bool:
	var bands := [[15.0, 68.0], [24.0, 65.6], [33.0, 68.0], [42.0, 65.6], [51.0, 68.0], [60.0, 67.5]]
	hold(1)
	if not await until(func() -> bool: return cell().x > 64.6, 120):
		return fail("never reached the shaft %s" % where())
	for i in 1200:
		var target := 67.5
		for band in bands:
			if cell().y < band[0] + 2.2:
				target = band[1]
				break
		steer(target, 2.0)
		press("move_up")
		await step()
		if interrupted():
			release("move_up")
			return fail("the shaft %s" % where())
		if player().is_on_floor():
			break
	release("move_up")
	return landed_on(60.0, 64.0, 70.0) or fail("never landed in the shaft %s" % where())


func incoming_bolt(reach: float) -> bool:
	var chest := player().global_position + Vector2(0.0, -14.0)
	for node in all_of("Bolt"):
		var bolt := node as Bolt
		if bolt != null and not bolt.reflected and bolt.global_position.distance_to(chest) < reach:
			return true
	return false


## glides the long pit and turns the quiller's bolt back with the ward on the way
func play_ward_glide(reach := 64.0, use_ward := true) -> bool:
	if not await stand_at(50.6):
		return false
	if use_ward:
		if not await until(func() -> bool: return incoming_bolt(reach), 300):
			return fail("the quiller never shoots %s" % where())
		var quillers := all_of("Quiller").size()
		press("ward")
		await until(func() -> bool: return all_of("Quiller").size() < quillers, 90)
		release("ward")
	if not await stand_at(54.0) or not await run_to(50.3, -1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	release("move_up")
	await wait(1)
	for i in 400:
		press("move_up")
		steer(16.8 if cell().x < 24.0 else 10.0)
		if use_ward and incoming_bolt(reach):
			press("ward")
		else:
			release("ward")
		await step()
		if interrupted() or player().is_on_floor():
			break
	release("move_up")
	release("ward")
	return landed_on(64.0, 15.0, 19.0) or fail("the glide over the pillar %s" % where())


func play_rail(release_x := 3.0) -> bool:
	if not await stand_at(16.6):
		return false
	var rail: RailHook = nearest("RailHook", Vector2(8.5, 54.5))
	if not await until(func() -> bool: return rail.travelled() < 2.0, 600):
		return fail("the rail never comes back %s" % where())
	if not await shoot(bite(rail)) or not await hooked_within(60):
		return fail("the rail was not hooked %s" % where())
	if not await until(func() -> bool: return cell().x < release_x, 400):
		await let_go()
		return fail("the rail did not carry %s" % where())
	await let_go()
	return await until(func() -> bool: return cell().y > 74.0, 200) or fail("never dropped down the well %s" % where())


func play_tier_crusher(delay := 0) -> bool:
	var crusher := crusher_at(6.0, 75.0)
	if not await stand_at(3.0):
		return false
	if not await window_of(crusher):
		return false
	await wait(delay)
	return await run_to(7.6, 1)


## the shade's floor spikes on the upper tier: in the air over them and down the hole by the axis
func play_tier_spikes(at := 7.6) -> bool:
	if cell().x < at and not await run_to(at, 1):
		return false
	await jump()
	return await until(func() -> bool: return cell().y > 84.0, 160) or fail("never dropped to the lower tier %s" % where())


## the bridge lives while the shade stands on its plates, the jump off its end beats the bridge folding up
func play_glass_bridge(jump_x := 7.8) -> bool:
	var bridge: SwitchBarrier = nearest("SwitchBarrier", Vector2(11.0, 87.5))
	if not await until_landed(87.0, 13.0, 16.0, 120):
		return fail("landed off the lower tier %s" % where())
	if not await stand_at(14.5):
		return false
	if not await until(func() -> bool: return bridge.is_open(), 200):
		return fail("the bridge never grows %s" % where())
	if not await run_to(jump_x, -1):
		return false
	await jump()
	return await until(func() -> bool: return cell().y > 92.0, 160) or fail("fell short of the well %s" % where())


func play_pocket_crusher(delay := 0) -> bool:
	var crusher := crusher_at(6.0, 95.0)
	if not await stand_at(3.5):
		return false
	if not await window_of(crusher):
		return false
	await wait(delay)
	return await stand_at(8.3)


## steps into the pocket so the shade lands on its latch, then recalls back up before the floor gives
func play_recall_pocket(recall_after := 12, use_recall := true) -> bool:
	await wait(70)
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().y > 106.0, 90):
		return fail("never reached the pocket floor %s" % where())
	hold(0)
	var latch: SwitchPlate = nearest("SwitchPlate", Vector2(33.0 - cell().x, 106.5))
	if not await until(func() -> bool: return latch.is_on(), 60):
		return fail("the shade never latched its plate %s" % where())
	await wait(recall_after)
	if use_recall:
		press("recall")
		await step()
		release("recall")
	if not await until(func() -> bool: return landed_on(101.0, 7.0, 9.0), 60):
		return fail("the recall did not bring the player back up %s" % where())
	if not await hop_to(14.6):
		return fail("missed the open trapdoor %s" % where())
	hold(1)
	return await until(func() -> bool: return cell().y > 110.0, 120) or fail("never fell through %s" % where())


func play_stairwell() -> bool:
	if not await until_landed(115.0, 12.0, 16.0, 120):
		return fail("landed off the stairwell %s" % where())
	return await run_on_to_the_checkpoint(-1)


## the shade's ceiling spikes, then the crusher straight into a second row of them
func play_inverted_nave(delay := 0) -> bool:
	if not await run_to(35.0, 1):
		return false
	if not await hop_held(9, 43.0) or not landed_on(178.0, 41.5, 44.5):
		return fail("the hop under the shade's first spikes %s" % where())
	var crusher := crusher_at(46.0, 171.0)
	if not await stand_at(42.8):
		return false
	if not await window_of(crusher):
		return false
	await wait(delay)
	if not await run_to(47.9, 1):
		return false
	return await hop_held(9, 55.0) and landed_on(178.0, 54.0, 56.4) or fail("the hop out of the crusher %s" % where())


## jumps the floor spikes only once the shade's saw overhead has gone by
func play_saw_overhead() -> bool:
	var saw: RailSaw = nearest("RailSaw", Vector2(61.0, 164.5))
	if not await stand_at(58.9):
		return false
	var heading := [saw_x(saw)]
	var behind := func() -> bool:
		var x := saw_x(saw)
		var right: bool = x > heading[0]
		heading[0] = x
		return right and x < 56.8
	if not await until(behind, 600):
		return fail("the saw never turns %s" % where())
	hold(1)
	await jump()
	return await until_landed(178.0, 64.0, 66.0, 120) or fail("came down off the far floor %s" % where())


func ledge_saw(row: float) -> RailSaw:
	var x := 66.0 if int(row - 190.0) % 40 < 20 else 75.0
	return nearest("RailSaw", Vector2(x, row + 4.5))


## the saw's x seen from the player's half, the shade's saws through the mirror
func saw_on_my_side(saw: RailSaw) -> float:
	var x := saw_x(saw)
	return x if x < 70.5 else 141.0 - x


## drops through each floor's hole once the saw below has swept away from it
func play_crypt_well(gap := 2.6) -> bool:
	hold(1)
	if not await until(func() -> bool: return not player().is_on_floor(), 120):
		return fail("never dropped into the well %s" % where())
	hold(0)
	for k in 9:
		var row := 190.0 + 10.0 * k
		if not await until_landed(row, 62.0, 70.0, 300):
			return fail("missed the floor at row %d %s" % [row, where()])
		var hole := 64.0 if k % 2 == 0 else 68.0
		var side := 1.0 if k % 2 == 0 else -1.0
		if not await stand_at(hole + side * 1.6):
			return false
		var saw := ledge_saw(row)
		var last := [saw_on_my_side(saw)]
		var away := func() -> bool:
			var x := saw_on_my_side(saw)
			var leaving: bool = (x - last[0]) * side > 0.0
			last[0] = x
			return leaving and (x - hole) * side > gap
		if not await until(away, 600):
			return fail("the saw under row %d never clears %s" % [row, where()])
		hold(-int(side))
		await until(func() -> bool: return absf(cell().x - hole) < 0.4, 40)
		hold(0)
	return await until_landed(280.0, 62.0, 70.0, 300) or fail("missed the crypt floor %s" % where())


## the last saw of the crypt is waited out, then the old way out is a portal
func play_crypt_portal() -> bool:
	var saw := saw_column(Vector2(62, 284))
	await until(func() -> bool: return saw.call() > 66.0, 400)
	await until(func() -> bool: return saw.call() < 63.6, 400)
	hold(1)
	await until(func() -> bool: return cell().x > 67.6, 60)
	hold(0)
	await until_landed(286.0)
	hold(-1)
	if not await until(func() -> bool: return cell().x < 61.0, 200):
		return fail("no portal %s" % where())
	await wait(6)
	return await run_to(57.0, -1)


func leap(x: float, direction := 0) -> bool:
	if not await run_and_jump_at(x, direction):
		return false
	await wait(4)
	return true


func step_to(x: float, row: float) -> bool:
	if not await hop_to(x):
		return fail("hop to row %s %s" % [row, where()])
	if absf(cell().y - row) > 0.3:
		return fail("missed row %s %s" % [row, where()])
	return true if absf(cell().x - x) < 0.7 else await stand_at(x)


func glide(direction: int, done: Callable, max_frames := 300) -> bool:
	press("move_up")
	hold(direction)
	for i in max_frames:
		if done.call():
			return true
		await step()
		if interrupted():
			return false
	return false


func jump_dash_up(at := -40.0) -> void:
	await jump()
	await until(func() -> bool: return player().velocity.y > at, 60)
	press("move_up")
	await dash(0)


func barrier(x: float, y: float) -> SwitchBarrier:
	return nearest("SwitchBarrier", Vector2(x, y)) as SwitchBarrier


func plate(x: float, y: float) -> SwitchPlate:
	return nearest("SwitchPlate", Vector2(x, y)) as SwitchPlate


func opened(gate: SwitchBarrier, max_frames := 200) -> bool:
	return await until(func() -> bool: return gate.is_open(), max_frames) or fail("never opened %s" % where())


func saw_column(near: Vector2) -> Callable:
	var saw: RailSaw = nearest("RailSaw", near)
	return func() -> float: return saw.blade_position().x / T


func saw_row(near: Vector2) -> Callable:
	var saw: RailSaw = nearest("RailSaw", near)
	return func() -> float: return saw.blade_position().y / T


## right after the blow of the crusher near the cell
func after_blow(x: float, y: float) -> bool:
	var crusher := crusher_at(x, y)
	if not await until(func() -> bool: return crusher.state != Crusher.State.IDLE, 400):
		return fail("the crusher never slams %s" % where())
	return await until(func() -> bool: return crusher.state == Crusher.State.REST or crusher.state == Crusher.State.IDLE, 400)


func play_high_and_deep() -> bool:
	if not await leap(52.9, -1) or not await until_landed(286.0):
		return fail("the first jump %s" % where())
	if not plate(48, 293).is_on():
		return fail("first pillar %s" % where())
	if not await stand_at(32.0):
		return false
	var saw := saw_column(Vector2(31, 292.5))
	await until(func() -> bool: return absf(saw.call() - 32.0) < 1.5, 300)
	await until(func() -> bool: return absf(saw.call() - 32.0) > 1.6, 300)
	await jump_dash_up()
	if not await until_landed(286.0) or not plate(32, 298).is_on():
		return fail("second pillar %s" % where())
	if not await run_to(23.0, -1):
		return false
	hold(0)
	await jump_dash_up()
	if not await until(func() -> bool: return player().velocity.y > 0.0 and cell().y > 275.5, 100):
		return fail("over the veil %s" % where())
	if not await glide(-1, func() -> bool: return cell().x < 11.0):
		return fail("the glide in the veil %s" % where())
	release("move_up")
	if not plate(13, 295).is_on():
		return fail("third pillar %s" % where())
	if not await run_to(3.0, -1):
		return false
	hold(0)
	return await until(func() -> bool: return cell().y > 343.8, 300) or fail("the shaft %s" % where())


## steps that are there only while the shade stands on the holder of the next one
func play_stair_he_holds() -> bool:
	if not await stand_at(9.4):
		return false
	# step row, its bridge cell, take-off x, stand x
	var steps := [[341, 15, 9.4, 13.0], [338, 6, 12.7, 8.2], [334, 15, 9.4, 14.4], [331, 6, 14.2, 12.2], [327, 15, 10.7, 13.6], [324, 6, 12.8, 8.2]]
	for row: Array in steps:
		if not await opened(barrier(row[1], row[0] + 0.5)):
			return false
		if row[0] == 327 and not await after_blow(19, 323):
			return false
		if row[0] == 331:
			if not await stand_at(13.6) or not await jump_and_drift(-1, 331.0, 12.3):
				return false
		elif not await stand_at(row[2]) or not await step_to(row[3], row[0]):
			return false
	return await leap(9.8, 1) and await until_landed(321.0, 15.5) or fail("over the wall %s" % where())


func play_place_for_two() -> bool:
	if not await stand_at(46.3):
		return false
	if not await opened(barrier(47, 308)) or not await after_blow(56, 306):
		return false
	await wait(24)
	if not await leap(42.6, -1) or not await until_landed(317.0):
		return fail("the low ledge %s" % where())
	if not await stand_at(37.6):
		return false
	hold(1)
	await jump()
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	press("move_up")
	await dash(1)
	await wait(6)
	release("move_up")
	if not await until_landed(311.0, 40.5):
		return fail("the beam %s" % where())
	if not await run_to(53.6, 1) or not await until_landed(321.0):
		return fail("through the gate %s" % where())
	return await run_to(66.5, 1)


func play_moth_holes(let_go_for := 21) -> bool:
	if not await stand_at(68.0) or not await run_and_jump_at(71.6, 1):
		return false
	if not await glide(1, func() -> bool: return cell().x > 90.4):
		return fail("before the first cloth %s" % where())
	release("move_up")
	await wait(let_go_for)
	if not await glide(1, func() -> bool: return player().is_on_floor()):
		return fail("the second cloth %s" % where())
	release("move_up")
	if absf(cell().y - 331.0) > 0.3:
		return fail("the middle ledge %s" % where())
	if not await run_and_jump_at(113.2, 1):
		return false
	if not await until(func() -> bool: return cell().x > 122.7, 90):
		return fail("the third cloth %s" % where())
	press("move_up")
	await dash(0)
	hold(1)
	var down := await until_landed(326.0, 125.6)
	release("move_up")
	return down or fail("the far ledge %s" % where())


## down on the left so the shade takes the traps, then up through the same traps
func play_where_he_walked() -> bool:
	if not await stand_at(127.0) or not await stand_at(130.0) or not await run_to(134.6, 1):
		return fail("the way in %s" % where())
	hold(0)
	if not await until(func() -> bool: return player().is_on_floor() and cell().y > 331.0, 100):
		return fail("first floor %s" % where())
	if not await stand_at(136.6) or not await after_blow(152, 327):
		return false
	await wait(20)
	if not await run_to(142.0, 1):
		return fail("under the crusher %s" % where())
	hold(0)
	if not await until_landed(340.0):
		return fail("second floor %s" % where())
	var saw := saw_row(Vector2(151.5, 340))
	if not await stand_at(142.6):
		return false
	await until(func() -> bool: return saw.call() < 341.0, 300)
	await until(func() -> bool: return saw.call() > 342.0, 300)
	if not await leap(141.0, -1) or not await until_landed(348.0):
		return fail("third floor %s" % where())
	if not await leap(135.4, 1):
		return false
	hold(1)
	if not await until_landed(356.0):
		return fail("the passage %s" % where())
	if not await run_to(153.6, 1) or not await step_to(157.6, 352.0) or not await stand_at(157.1):
		return false
	hold(-1)
	if not await step_to(155.0, 348.0) or not await stand_at(155.8) or not await leap(155.0, -1) or not await until_landed(344.0):
		return fail("first floor up %s" % where())
	if not await stand_at(146.7):
		return false
	await until(func() -> bool: return saw.call() < 341.0, 300)
	await until(func() -> bool: return saw.call() > 342.4, 300)
	if not await leap(148.4, 1) or not await until_landed(340.0):
		return fail("past the saw %s" % where())
	if not await stand_at(155.6) or not await step_to(157.6, 336.0) or not await stand_at(157.4) or not await step_to(154.2, 332.0):
		return false
	if not await after_blow(152, 327) or not await stand_at(150.1):
		return false
	if not await step_to(147.6, 328.0) or not await stand_at(148.4) or not await step_to(150.9, 324.0):
		return false
	var top := saw_column(Vector2(134, 322))
	if not await stand_at(150.6):
		return false
	await until(func() -> bool: return top.call() > 137.0, 300)
	await until(func() -> bool: return top.call() < 135.4, 300)
	if not await leap(151.6, 1) or not await until_landed(320.0) or not await stand_at(156.4):
		return fail("the top %s" % where())
	return await run_to(159.2, 1)


func bolts_in_walls() -> Array[Node]:
	return get_tree().root.find_children("*", "Bolt", true, false).filter(func(node: Node) -> bool: return (node as Bolt).is_stuck())


## jumps `before` ticks ahead of the lock so that the bolt sticks high enough, returns its cell
func be_shot(at: Vector2, before := 8) -> Vector2:
	var quiller: Quiller = nearest("Quiller", at)
	await until(func() -> bool: return not quiller.is_aiming(), 120)
	if not await until(func() -> bool: return quiller.is_aiming(), 300):
		fail("the quiller never aims %s" % where())
		return Vector2.ZERO
	var had := bolts_in_walls()
	var from_x := cell().x
	await wait(24 - before)
	await jump()
	var found: Array[Node] = []
	for i in 130:
		steer(from_x)
		await step()
		if player().velocity.y > 0.0:
			release("move_up")
		found = bolts_in_walls().filter(func(node: Node) -> bool: return node not in had)
		if not found.is_empty():
			break
	hold(0)
	if found.is_empty():
		fail("no nail %s" % where())
		return Vector2.ZERO
	return (found[0].get_node("Peg") as Node2D).global_position / T


func onto_nail(nail: Vector2) -> bool:
	if nail == Vector2.ZERO:
		return false
	await jump()
	for i in 70:
		steer(nail.x)
		await step()
		if player().velocity.y > 0.0:
			release("move_up")
		if i > 6 and player().is_on_floor():
			break
	hold(0)
	release("move_up")
	return absf(cell().y - nail.y) < 0.7 or fail("not on the nail %s" % where())


## jump, then wall jump from the wall beside the nail onto the floor above
func off_the_nail(wall: int, row: float) -> bool:
	hold(wall)
	await jump()
	await until(func() -> bool: return player().velocity.y > -40.0, 60)
	release("move_up")
	await step()
	press("move_up")
	await step()
	hold(-wall)
	await wait(14)
	release("move_up")
	return await until_landed(row, -INF, INF, 120) or fail("missed the floor above %s" % where())


func play_nails() -> bool:
	if not await run_to(162.2, 1):
		return false
	hold(0)
	if not await until_landed(336.0) or not await stand_at(170.3):
		return fail("into the tower %s" % where())
	if not await onto_nail(await be_shot(Vector2(182, 335))) or not await off_the_nail(-1, 326.0):
		return false
	if not await stand_at(178.7) or not await onto_nail(await be_shot(Vector2(166, 325))) or not await off_the_nail(1, 316.0):
		return false
	if not await stand_at(170.3) or not await onto_nail(await be_shot(Vector2(182, 315))) \
			or not await onto_nail(await be_shot(Vector2(182, 315), 10)):
		return false
	await jump()
	await wait(12)
	hold(-1)
	if not await until_landed(305.0, -INF, 168.0, 120):
		return fail("over the sill %s" % where())
	return await run_to(156.0, -1)


## a jump held for `held` ticks while running on
func cut_jump(x: float, direction: int, held: int) -> bool:
	if not await run_to(x, direction):
		return false
	press("move_up")
	await wait(held)
	release("move_up")
	await wait(3)
	return not interrupted()


func play_two_mirrors() -> bool:
	var roof := saw_column(Vector2(128, 298))
	if not await step_to(150.2, 305.0):
		return false
	for x: float in [148.4, 123.6, 100.6]:
		if not await cut_jump(x, -1, 8) or not await until_landed(305.0):
			return fail("the thorns under the glass at %s %s" % [x, where()])
	if not await stand_at(85.8) or not await step_to(84.5, 302.0) or not await step_to(87.2, 298.0) or not await stand_at(86.8) \
			or not await step_to(88.6, 295.0):
		return false
	for jump_at: Array in [[92.2, 7], [111.4, 9]]:
		if not await cut_jump(jump_at[0], 1, jump_at[1]) or not await until_landed(295.0):
			return fail("the thorns on the ceiling at %s %s" % [jump_at[0], where()])
	if not await stand_at(120.6):
		return false
	await until(func() -> bool: return roof.call() > 130.0, 400)
	await until(func() -> bool: return roof.call() < 128.4, 400)
	if not await leap(cell().x, 1) or not await until_landed(295.0):
		return fail("the saw on the ceiling %s" % where())
	if not await cut_jump(134.4, 1, 9):
		return fail("the hole %s" % where())
	return await until_landed(295.0, 141.0)


func recall() -> void:
	press("recall")
	await step()
	release("recall")


func play_one_second() -> bool:
	if not await run_to(154.0, 1) or not await step_to(158.6, 291.0) or not await stand_at(158.4) or not await step_to(155.0, 288.0) \
			or not await stand_at(153.8) or not await step_to(151.5, 285.0) or not await stand_at(134.5):
		return false
	var crusher := crusher_at(122.0, 278.0)
	await until(func() -> bool: return crusher.state == Crusher.State.REST, 300)
	await wait(40)
	if not await run_to(122.6, -1):
		return fail("into the pocket %s" % where())
	hold(0)
	await wait(12)
	await recall()
	await wait(40)
	if cell().x < 125.0:
		return fail("still in the pocket %s" % where())
	if not await stand_at(150.2) or not await step_to(151.6, 281.0) or not await step_to(148.2, 278.0):
		return false
	if not await opened(barrier(147, 275)) or not await stand_at(147.8) or not await step_to(145.6, 275.0):
		return false
	if not await leap(143.4, -1) or not await until_landed(275.0, -INF, 134.6):
		return fail("over the pit %s" % where())
	if not await stand_at(130.6):
		return false
	var from := Engine.get_physics_frames()
	if not await leap(133.6, 1):
		return fail("back over the pit %s" % where())
	await wait(4)
	release("move_up")
	await step()
	await dash(1)
	if not await until(func() -> bool: return plate(145, 275).is_on(), 90):
		return fail("the far plate %s" % where())
	hold(0)
	await wait(maxi(0, 56 - (Engine.get_physics_frames() - from)))
	await recall()
	await wait(20)
	return await run_to(125.0, -1) or fail("the gate of two times %s" % where())


func jump_and_drift(direction: int, row: float, enough: float) -> bool:
	hold(0)
	await jump()
	hold(direction)
	await until(func() -> bool: return (cell().x - enough) * direction > 0.0, 60)
	hold(0)
	return await until_landed(row) or fail("drift onto row %s %s" % [row, where()])


# the ring of saws measured from its lower left corner, clockwise, in cells
func ring_spot(along: float) -> Vector2:
	along = fposmod(along, 142.0)
	if along < 57.0:
		return Vector2(129.5, 261.5 - along)
	if along < 71.0:
		return Vector2(129.5 + along - 57.0, 204.5)
	if along < 128.0:
		return Vector2(143.5, 204.5 + along - 71.0)
	return Vector2(143.5 - along + 128.0, 261.5)


func ring_place(blade: Vector2) -> float:
	if absf(blade.x - 129.5) < 0.05:
		return 261.5 - blade.y
	if absf(blade.y - 204.5) < 0.05:
		return 57.0 + blade.x - 129.5
	if absf(blade.x - 143.5) < 0.05:
		return 71.0 + blade.y - 204.5
	return 128.0 + 143.5 - blade.x


## true when no saw comes near him or the shade during a hop from here over `edge` to `end`
func hop_is_free(row: float, edge: float, end: float) -> bool:
	var places: Array[float] = []
	for saw: RailSaw in all_of("RailSaw"):
		var blade := saw.blade_position() / T
		if blade.x > 129.0 and blade.x < 144.0 and blade.y > 204.0 and blade.y < 262.0:
			places.append(ring_place(blade))
	var x := cell().x
	var way := signf(end - edge)
	var pace := 0.0
	var air := -1
	var gone := false
	for tick in range(1, 75):
		pace = minf(pace + 125.0 / 60.0, 13.75)
		x += way * pace / 60.0
		if (x - edge) * way > 0.0 and not gone:
			gone = true
			air = -2
			pace = 13.75
		var height := 0.0
		if air != -1 or (x - edge) * way > 0.0:
			air += 1
			var t := maxf(air, 0.0) / 60.0
			height = (370.0 * t - 490.0 * t * t) / T
			if (x - end) * way > 0.0 or t > 0.5:
				return true
		var mine := Rect2(x - 0.55, row - height - 2.05, 1.1, 2.1)
		var mirrored := Rect2(273.0 - x - 0.55, row - height - 2.05, 1.1, 2.1)
		for place in places:
			var blade := ring_spot(place + 5.0 * tick / 60.0)
			if blade.clamp(mine.position, mine.end).distance_to(blade) < 0.75 \
					or blade.clamp(mirrored.position, mirrored.end).distance_to(blade) < 0.75:
				return false
	return true


## each hop: stand x, take-off x, landing x, row landed on
func bead_hops(hops: Array) -> bool:
	for h: Array in hops:
		if not await stand_at(h[0]):
			return false
		var here := cell().y
		if not await until(func() -> bool: return hop_is_free(here, h[1], h[2]), 900):
			return fail("the saws never leave a gap %s" % where())
		if not await leap(h[1], 1 if h[2] > h[0] else -1) or not await until_landed(h[3]):
			return fail("hop onto row %s %s" % [h[3], where()])
	return true


func play_rosary() -> bool:
	if not await stand_at(124.6) or not await step_to(123.2, 271.0) or not await stand_at(123.3) or not await step_to(125.6, 267.0) \
			or not await stand_at(124.8) or not await jump_and_drift(1, 263.0, 126.0) or not await stand_at(126.6):
		return false
	if not await bead_hops([[126.6, 127.6, 134.0, 259.0], [134.6, 133.2, 125.0, 255.0], [124.4, 126.6, 133.5, 251.0],
			[134.6, 133.2, 125.0, 247.0], [124.4, 126.6, 133.5, 243.0], [134.6, 133.2, 125.0, 239.0]]):
		return false
	if not await stand_at(124.6) or not await jump_and_drift(1, 235.0, 126.0):
		return false
	if not await bead_hops([[126.4, 127.6, 134.0, 235.0]]) or not await run_to(139.0, 1):
		return false
	return await bead_hops([[139.6, 141.6, 147.0, 231.0], [148.4, 146.4, 139.0, 227.0], [138.6, 140.6, 147.0, 223.0],
			[148.4, 146.4, 139.0, 219.0], [138.6, 140.6, 147.0, 215.0], [148.4, 146.4, 139.0, 211.0], [138.6, 140.6, 147.0, 207.0]])


func play_up_to_the_slabs() -> bool:
	if not await stand_at(147.6):
		return false
	hold(0)
	await jump()
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	press("move_up")
	await dash(0)
	await until(func() -> bool: return cell().y < 199.4, 40)
	hold(1)
	if not await until_landed(200.0, 149.6):
		return fail("the last ledge %s" % where())
	if not await stand_at(150.4) or not await step_to(151.8, 197.0):
		return false
	return await run_to(153.0, 1)


## runs the glass from stone to stone while the saw below is away, then the lift
func play_stone(start_after := 92) -> bool:
	var saw := saw_column(Vector2(175, 199))
	if not await stand_at(160.2):
		return false
	await until(func() -> bool: return saw.call() > 163.0, 600)
	await until(func() -> bool: return saw.call() < 160.62, 600)
	await wait(start_after)
	if not await run_to(188.0, 1) or not await stand_at(188.8):
		return fail("over the slabs %s" % where())
	var lift := crusher_at(191.0, 188.0)
	if not await until(func() -> bool: return lift.state == Crusher.State.REST, 400):
		return fail("the lift never comes down")
	hold(1)
	await jump()
	await until(func() -> bool: return cell().x > 191.0, 60)
	release("move_up")
	await stand_at(191.6, 30)
	if not await until(func() -> bool: return cell().y < 187.2, 300):
		return fail("the lift %s" % where())
	return await run_to(150.6, -1)


## lets go before each blade, falls for 10 ticks and hooks again
func play_ride() -> bool:
	if not await stand_at(148.4):
		return false
	var rail: RailHook = nearest("RailHook", Vector2(146.5, 181.5))
	await wait(100)
	if not await stand_at(148.4) or not await shoot(bite(rail)) or not await hooked_within(60):
		return fail("the rail was not hooked %s" % where())
	hold(0)
	for x: float in [133.6, 125.6, 113.6, 104.6]:
		if not await until(func() -> bool: return cell().x < x, 900):
			return fail("the rail did not carry %s" % where())
		_click(false)
		hold(-1)
		await wait(10)
		point_mouse_at(bite(rail))
		_click(true)
		if not await hooked_within(40):
			return fail("no hook after the blade at %s %s" % [x, where()])
		await wait(20)
		hold(0)
	if not await until(func() -> bool: return cell().x < 95.8, 900):
		return fail("the end of the ride %s" % where())
	await let_go()
	# the door at the foot of the wall may take him before he lands
	var down := func() -> bool: return cell().y < 130.0 or landed_on(183.0)
	return await until(down, 400) or fail("off the rail %s" % where())


## steps off the plate and slams before the trapdoor far below shuts, when the saws are aside
func play_blow() -> bool:
	var saw := saw_column(Vector2(95, 188))
	# edge x, row landed on, ticks after the top saw has turned at its left end
	for stage: Array in [[90.4, 205.0, 10], [87.4, 226.0, 80]]:
		if not await stand_at(stage[0]):
			return false
		await until(func() -> bool: return saw.call() < 90.8, 130)
		await until(func() -> bool: return saw.call() >= 90.8, 130)
		await wait(stage[2])
		hold(-1)
		if not await until(func() -> bool: return not player().is_on_floor(), 120):
			return fail("no edge %s" % where())
		hold(0)
		await wait(1)
		await slam()
		await until(func() -> bool: return player().is_on_floor(), 120)
		if absf(cell().y - stage[1]) > 0.3:
			return fail("the trapdoor was shut %s" % where())
		await wait(8)
	return true


## `ticks_after` the top left hammer starts to shake
func on_the_beat(ticks_after: int) -> bool:
	var hammer := crusher_at(106.0, 227.0)
	await until(func() -> bool: return hammer.state == Crusher.State.IDLE, 300)
	if not await until(func() -> bool: return hammer.state != Crusher.State.IDLE, 300):
		return fail("the hammer never strikes")
	await wait(ticks_after)
	return true


## up through the hole in the middle wall
func over_the_wall(direction: int, clear: float) -> bool:
	hold(0)
	await jump()
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	press("move_up")
	await dash(0)
	hold(direction)
	return await until(func() -> bool: return (cell().x - clear) * direction > 0.0, 90) or fail("the hole in the wall %s" % where())


func play_four_panes(first := 6, second := 63) -> bool:
	if cell().x < 97.0 and not await run_to(98.4, 1):
		return false
	hold(0)
	if not await until_landed(244.0) or not await stand_at(102.0) or not await on_the_beat(first):
		return fail("the top left pane %s" % where())
	if not await run_to(107.6, 1) or not await stand_at(108.0) or not await over_the_wall(1, 110.4):
		return fail("first crossing %s" % where())
	if not await until_landed(244.0) or not await stand_at(116.0) or not await run_to(120.4, 1):
		return fail("the top right pane %s" % where())
	hold(0)
	if not await until_landed(259.0) or not await stand_at(116.0) or not await on_the_beat(second):
		return fail("the bottom right pane %s" % where())
	if not await run_to(111.4, -1) or not await stand_at(111.0) or not await over_the_wall(-1, 108.6):
		return fail("second crossing %s" % where())
	if not await until_landed(259.0) or not await stand_at(102.0):
		return fail("the bottom left pane %s" % where())
	return await run_to(94.6, -1)


func play_door() -> bool:
	if not await run_to(82.6, -1):
		return fail("to the shaft %s" % where())
	hold(0)
	if not await until_landed(286.0) or not await stand_at(79.6):
		return fail("down the shaft %s" % where())
	var saw := saw_column(Vector2(62, 284))
	await until(func() -> bool: return saw.call() < 64.0, 400)
	await until(func() -> bool: return saw.call() > 66.6, 400)
	hold(-1)
	return await until(func() -> bool: return level.is_completed(), 120) or fail("missed the exit %s" % where())


## a jump on the run, let go of after `held` ticks, followed until he lands
func hop_over(x: float, held: int) -> bool:
	if not await run_to(x, 1):
		return false
	press("move_up")
	for i in 90:
		await step()
		if i == held or player().velocity.y > 0.0:
			release("move_up")
		if interrupted() or (i > 6 and player().is_on_floor()):
			break
	release("move_up")
	return not interrupted()


## every ledge: waits for the saw ahead, then crosses the floor that gives way without a stop
func play_giving_floor() -> bool:
	# ledge x, saw column, its turn, ticks after it, jumps as x and ticks held, next ledge x
	var spans: Array[Array] = [
		[102.5, 113.0, false, 24, [], 120.8],
		[121.5, 134.0, false, 99, [[126.4, 90]], 138.8],
		[139.5, 146.0, false, 87, [], 156.8],
		[157.5, 167.0, true, 12, [[162.0, 90]], 174.8],
		[175.5, 190.0, false, 36, [[179.3, 3]], 192.8],
	]
	if cell().y > 150.0:
		hold(-1 if cell().x > 94.0 else 1)
		if not await until(func() -> bool: return cell().y < 130.0, 300):
			return fail("the door at the wall %s" % where())
		await stop()
	for span: Array in spans:
		if not await stand_at(span[0]):
			return fail("no ledge %s" % where())
		var near := Vector2(span[1], 122.0)
		var along: bool = span[2]
		var saw := saw_column(near) if along else saw_row(near)
		var mark := 171.0 if along else 125.5
		await until(func() -> bool: return saw.call() > mark, 600)
		await until(func() -> bool: return saw.call() <= mark, 600)
		await wait(span[3])
		hold(1)
		for jumping: Array in span[4]:
			if not await hop_over(jumping[0], jumping[1]):
				return fail("the jump over the floor %s" % where())
		if not await run_to(span[5], 1) or not landed_on(120.0):
			return fail("fell through the floor %s" % where())
	hold(1)
	return await until_landed(146.0) or fail("down the shaft %s" % where())


## jumps off to the left and glides from the peak on
func fly_off(x: float) -> bool:
	if not await run_to(x, -1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	release("move_up")
	await wait(1)
	return not interrupted()


## the one dash of a flight, upwards, and the glide goes on
func climb_in_flight() -> void:
	release("move_up")
	await wait(1)
	press("move_up")
	await dash(0)
	await wait(9)


## sinks under what waits for his reflection, climbs, and on the second flight climbs only behind the blade
func play_one_breath(sink_at := 178.0, sink_to := 146.4, first := 164.0, second := 115.6) -> bool:
	if not await stand_at(189.0) or not await fly_off(186.0):
		return fail("no first flight")
	if not await glide(-1, func() -> bool: return cell().x < sink_at):
		return fail("before the blades")
	release("move_up")
	await until(func() -> bool: return cell().y > sink_to, 60)
	if not await glide(-1, func() -> bool: return cell().x < first):
		return fail("over the first blades")
	await climb_in_flight()
	if not await glide(-1, func() -> bool: return cell().x < 151.0) :
		return fail("the first flight")
	release("move_up")
	if not await until_landed(149.0) or not await stand_at(149.0) or not await fly_off(146.0):
		return fail("the rock in the middle")
	if not await glide(-1, func() -> bool: return cell().x < second):
		return fail("the long flight")
	await climb_in_flight()
	if not await glide(-1, func() -> bool: return cell().x < 102.6):
		return fail("the end of the long flight")
	release("move_up")
	hold(-1)
	if not await until(func() -> bool: return cell().y > 170.0, 300):
		return fail("the door at the far end")
	hold(0)
	return await until_landed(183.0) or fail("off the ride ledge %s" % where())
