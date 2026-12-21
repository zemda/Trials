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
		press("ward")
		await until(func() -> bool: return all_of("Quiller").is_empty(), 90)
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
func play_glass_bridge(jump_x := 8.4) -> bool:
	var bridge: SwitchBarrier = nearest("SwitchBarrier", Vector2(9.0, 87.5))
	if not await until_landed(87.0, 12.0, 16.0, 120):
		return fail("landed off the lower tier %s" % where())
	if not await stand_at(13.0):
		return false
	if not await until(func() -> bool: return bridge.is_open(), 200):
		return fail("the bridge never grows %s" % where())
	if not await run_to(jump_x, -1):
		return false
	await jump()
	await dash(-1)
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
	for k in 10:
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
	return await until(func() -> bool: return level.is_completed(), 300) or fail("never reached the way out %s" % where())
