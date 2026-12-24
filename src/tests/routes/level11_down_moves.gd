extends LevelRoute
## Level 11 under the old exit: the floors, the herd's hall and the ride on the ram's back.

var _ram: Ram


func rx() -> float:
	return _ram.global_position.x / T if is_instance_valid(_ram) else -999.0


func ram_at(x: float, row: float) -> Ram:
	return nearest("Ram", Vector2(x, row)) as Ram


func is_in(enemy: Enemy, state: StringName) -> bool:
	return is_instance_valid(enemy) and enemy.fsm.current_state.state_name == state


func ram_is(state: StringName) -> bool:
	return is_in(_ram, state)


## the key is held one tick longer than in slam()
func slam_held() -> void:
	press("slam")
	await step()
	await step()
	release("slam")


## a hop and a slam on the spot, through panes it goes on falling
func smash(up := 8) -> bool:
	press("move_up")
	await wait(up)
	release("move_up")
	await wait(2)
	await slam_held()
	return await until(func() -> bool: return player().is_on_floor(), 60)


func fall(row: float) -> bool:
	return await until(func() -> bool: return player().is_on_floor() and cell().y > row - 0.3, 200)


## holds the jump key for `key` ticks and waits to stand past `x`
func jump_over_to(x: float, direction: int, key: int) -> bool:
	press("move_up")
	await wait(key)
	release("move_up")
	return await until(func() -> bool: return player().is_on_floor() and (cell().x - x) * direction > 0.0, 90)


## steers in the air to a column until it stands
func land_at(x: float, frames := 120) -> bool:
	for i in frames:
		steer(x)
		await step()
		release_jump_after_the_peak()
		if interrupted() or i > 3 and player().is_on_floor():
			break
	hold(0)
	return deaths == 0


## waits for the charge and goes over it
func over_the_ram(margin := 7.0) -> bool:
	if not await until(func() -> bool: return ram_is(&"CHARGE") and absf(rx() - cell().x) < margin, 400):
		return fail("no charge")
	var side := signf(rx() - cell().x)
	hold(0)
	press("move_up")
	await until(func() -> bool: return signf(rx() - cell().x) != side, 60)
	release("move_up")
	return deaths == 0


## steers over the ram in the air and slams on it, true when it threw us up
func slam_on(ram: Ram, frames := 90) -> bool:
	for i in frames:
		var v := ram.velocity
		var dx := ram.global_position.x / T + v.x / T * 0.2 - cell().x
		hold(0 if absf(dx) < 0.5 else int(signf(dx)))
		await step()
		release_jump_after_the_peak()
		var above := ram.global_position.y / T - cell().y
		if absf(dx) < (0.6 if absf(v.x) > 20.0 else 1.15) and above > 2.8 and player().velocity.y > -170.0:
			break
		if i > 6 and player().is_on_floor() and above > 2.2:
			hold(0)
			await stop(3)
			press("move_up")
			await wait(9)
			break
	hold(0)
	release("move_up")
	await slam_held()
	press("move_up")
	for i in 40:
		if player().velocity.y < -390.0:
			break
		await step()
	return player().velocity.y < -390.0


## room 1: three panes, the way on is not the first one
func play_three_floors() -> bool:
	if not await stand_at(337.5) or not await smash() or not await fall(6):
		return fail("floors: first pane")
	if not await stand_at(338.5) or not await smash() or not await fall(13):
		return fail("floors: second pane")
	if not await smash(5) or not await fall(20):
		return fail("floors: into the hall")
	if not await stand_at(326.6) or not await smash() or not await fall(27):
		return fail("floors: into the chamber")
	await run_to(327.4, 1)
	hold(-1)
	if not await until(func() -> bool: return player().velocity.y < -400.0, 90):
		return fail("floors: the spring")
	var back := func() -> bool:
		steer(330.0 if cell().y < 20.0 else 326.5)
		return player().is_on_floor() and cell().x > 328.5
	if not await until(back, 150):
		return fail("floors: back in the hall")
	await run_to(337.6, 1)
	var on_the_lid := func() -> bool:
		steer(338.5)
		return player().is_on_floor() and cell().y > 26.0
	if not await until(on_the_lid, 90):
		return fail("floors: through the opened lid")
	await smash()
	return await fall(34) or fail("floors: to the bottom")


## room 2: the ram breaks three walls of ice
func play_matador() -> bool:
	_ram = ram_at(374, 36)
	await run_to(358.5, 1)
	await fall(37)
	if not await stand_at(361.5) or not await over_the_ram():
		return false
	await run_to(377.0, 1)
	if not await stand_at(379.5) or not await over_the_ram():
		return false
	await run_to(403.2, 1)
	await stop(6)
	hold(1)
	await until(func() -> bool: return not player().is_on_floor(), 60)
	hold(0)
	if not await fall(46):
		return fail("matador: down with it")
	if not await stand_at(408.0) or not await over_the_ram():
		return false
	if not await stand_at(411.0) or not await until(func() -> bool: return ram_is(&"CHARGE") and rx() > 404.0 and player().is_on_floor(), 400):
		return fail("matador: no charge at the spikes")
	hold(1)
	if not await jump_over_to(416.4, 1, 24):
		return fail("matador: over the spikes")
	await run_to(435.6, 1)
	await stop()
	await until(func() -> bool: return ram_is(&"WINDUP") and rx() > 439.0, 300)
	await stand_at(438.0)
	if not await until(func() -> bool: return rx() < 434.0, 200):
		return fail("matador: it does not run over the pit")
	press("move_up")
	await wait(3)
	hold(1)
	await until(func() -> bool: return cell().x > 440.0, 60)
	release("move_up")
	await stand_at(440.4)
	await until(func() -> bool: return ram_is(&"CHARGE") and _ram.velocity.x > 0.0 and rx() < 436.0, 500)
	await stand_at(438.0)
	if not await until(func() -> bool: return rx() > 442.0, 200):
		return fail("matador: no second pass")
	press("move_up")
	await wait(3)
	hold(1)
	await until(func() -> bool: return cell().x > 447.4, 160)
	press("move_up")
	await until(func() -> bool: return cell().x > 452.6, 120)
	release("move_up")
	return await land_at(455.2) or fail("matador: the last step")


## waits till the press is on its way up
func rising(press_block: Crusher) -> bool:
	return await until(func() -> bool: return press_block.state == Crusher.State.RETURN and press_block.return_ticks > 2 and press_block.travel > 8.0, 400)


func top_row(press_block: Crusher) -> float:
	return (press_block.body.global_position.y - press_block.pixel_size().y * 0.5) / T


## room 3: one press is a lift, the floor under the other is broken away so that its back comes down
func play_press() -> bool:
	var first := nearest("Crusher", Vector2(458, 31)) as Crusher
	var second := nearest("Crusher", Vector2(473, 13)) as Crusher
	if first.state == Crusher.State.IDLE:
		await run_to(457.6, 1)
	hold(-1)
	await until(func() -> bool: return cell().x < 455.3, 60)
	hold(0)
	if not await until(func() -> bool: return first.state == Crusher.State.REST, 200):
		return fail("press: the first does not fall")
	press("move_up")
	hold(1)
	await until(func() -> bool: return cell().x > 457.6, 60)
	await land_at(458.6)
	if not await until(func() -> bool: return top_row(first) < 30.8, 300):
		return fail("press: no ride up")
	await run_and_jump_at(459.6, 1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x > 462.6, 90):
		return fail("press: into the corridor")
	await stand_at(472.0)
	await smash(5)
	hold(-1)
	await until(func() -> bool: return cell().x < 471.1, 60)
	hold(0)
	await rising(second)
	if not await until(func() -> bool: return top_row(second) < 18.4, 200):
		return fail("press: the second does not lift")
	await run_to(471.3, 1)
	if not await jump_over_to(475.2, 1, 4):
		return fail("press: hop under it")
	await stand_at(475.2)
	await smash(5)
	hold(1)
	await until(func() -> bool: return cell().x > 477.0, 60)
	hold(0)
	await until(func() -> bool: return second.state == Crusher.State.IDLE, 300)
	await run_to(475.6, -1)
	press("move_up")
	await wait(4)
	release("move_up")
	if not await until(func() -> bool: return player().is_on_floor() and cell().x < 471.8, 90):
		return fail("press: hop back")
	hold(0)
	if not await until(func() -> bool: return second.state == Crusher.State.REST, 200):
		return fail("press: it does not fall through")
	press("move_up")
	await land_at(473.4)
	if not await until(func() -> bool: return top_row(second) < 12.6, 300):
		return fail("press: no second ride")
	press("move_up")
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x > 476.4, 90):
		return fail("press: off at the top")
	release("move_up")
	await run_to(481.0, 1)
	hold(0)
	return deaths == 0


## room 4: rams on pillars are the only ground, the last one walks
func play_backs() -> bool:
	var one := ram_at(496, 14)
	var two := ram_at(512, 10)
	var walker := ram_at(528, 12)
	await run_and_jump_at(486.2, 1)
	if not await slam_on(one):
		return fail("backs: first bounce")
	await land_at(500.6)
	await stand_at(499.6)
	await run_and_jump_at(502.2, 1)
	if not await slam_on(two):
		return fail("backs: second bounce")
	await land_at(516.6)
	await stand_at(515.6)
	var in_reach := func() -> bool:
		var x := walker.global_position.x / T
		return x > 524.8 and x < 526.0 and walker.velocity.x > 0.0
	if not await until(in_reach, 700):
		return fail("backs: the walker")
	await run_and_jump_at(518.2, 1)
	if not await slam_on(walker):
		return fail("backs: third bounce")
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x > 533.5, 120):
		return fail("backs: the far lip")
	release("move_up")
	await run_to(549.0, 1)
	return deaths == 0 and cell().x > 548.0


## room 5: what he breaks lets the ice follow him
func play_dive() -> bool:
	hold(1)
	await until(func() -> bool: return cell().x > 553.9, 120)
	hold(0)
	await slam_held()
	if not await fall(19):
		return fail("dive: first floor")
	await stand_at(557.9)
	await smash(5)
	await fall(28)
	await smash(5)
	return await until(func() -> bool: return player().is_on_floor() and cell().y > 35.0, 200) or fail("dive: the bottom")


## room 6: the floor is broken for the ram, then he follows and gets on its back
func play_mount() -> bool:
	_ram = ram_at(530, 43)
	await run_to(553.4, -1)
	await fall(44)
	await run_to(549.0, -1)
	hold(0)
	if not await over_the_ram(5.6):
		return false
	await until(func() -> bool: return player().is_on_floor(), 60)
	await stand_at(541.0)
	await smash(5)
	await run_and_jump_at(541.6, -1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x < 537.0, 90):
		return fail("mount: over the hole")
	await stand_at(537.0)
	await smash(5)
	await stand_at(534.6)
	if not await until(func() -> bool: return _ram.global_position.y / T > 50.0, 400):
		return fail("mount: it does not fall in")
	await run_to(537.6, 1)
	await fall(60)
	return await board(rx() - 7.4) or fail("mount: aboard")


## stands in front of the ram, is seen and comes down on its back
func board(x: float) -> bool:
	await stand_at(x)
	for i in 400:
		if ram_is(&"CHARGE") and rx() - cell().x < 7.6:
			break
		await step()
	press("move_up")
	for i in 70:
		if player().velocity.y > 0.0 and absf(rx() - cell().x) < 3.0:
			steer(rx() - 0.4)
		else:
			hold(0)
		await step()
		release_jump_after_the_peak()
		if interrupted() or i > 8 and player().is_on_floor():
			break
	hold(0)
	return deaths == 0 and absf(rx() - cell().x) < 1.7


## jumps off the back `lead` cells before the wall and comes down on it behind
func over_the_wall(wall: float, lead: float) -> bool:
	while rx() > wall + lead + 0.4 and not interrupted():
		steer(rx() - 0.3)
		await step()
	await until(func() -> bool: return rx() < wall + lead, 600)
	hold(-1)
	await wait(4)
	press("move_up")
	for i in 70:
		if i == 40:
			release("move_up")
		hold(-1 if cell().x > rx() - 0.6 or player().velocity.x > -90.0 else 0)
		await step()
		if interrupted() or i > 6 and player().is_on_floor():
			break
	release("move_up")
	hold(0)
	return deaths == 0 or fail("ride: wall %d" % wall)


## jumps off at the end of a leg and walks up to the next ram
func change_rams(next: Ram) -> bool:
	press("move_up")
	hold(-1)
	await until(func() -> bool: return cell().x < rx() - 2.0, 60)
	release("move_up")
	_ram = next
	await until(func() -> bool: return player().is_on_floor() and cell().x < rx() - 5.4, 200)
	return await board(rx() - 7.4) or fail("ride: board again")


## room 7: seven walls on the backs of three rams, over the spikes
func play_ride() -> bool:
	if not await over_the_wall(518, 4.6) or not await over_the_wall(505, 4.8):
		return false
	await until(func() -> bool: return rx() < 498.6 or not ram_is(&"CHARGE"), 300)
	if not await change_rams(ram_at(491, 59)):
		return false
	if not await over_the_wall(468, 4.6) or not await over_the_wall(452, 4.8):
		return false
	await until(func() -> bool: return rx() < 438.6 or not ram_is(&"CHARGE"), 300)
	if not await change_rams(ram_at(431, 59)):
		return false
	if not await over_the_wall(411, 4.8) or not await over_the_wall(397, 4.6) or not await over_the_wall(381, 4.8):
		return false
	await until(func() -> bool: return rx() < 370.8 or not ram_is(&"CHARGE"), 400)
	press("move_up")
	hold(-1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x < 366.0, 90):
		return fail("ride: off at the end")
	release("move_up")
	await stop()
	return deaths == 0
