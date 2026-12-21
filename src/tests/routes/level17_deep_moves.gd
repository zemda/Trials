extends "res://tests/routes/level17_moves.gd"
## Level 17 "Cinderdeep": the moves of the deep rooms, the heavy plate and the crossfire.

const VENT_ROW := 27.0
const PLATE_ROW := 31.0
const GATE_ROW := 12.0
const RECALL_LAG := 4
const HOVER := 16
const TUNNEL_ROW := 24.0
const WARD_REACH := 34.0
const CHEST := Vector2(0.0, -16.0)
const FIRE_ROW := 38.0
const HOP_LEAD := 91
const HOP_STAND := 0.8
const HOP_APEX := 60.0


func tap(action: StringName) -> void:
	press(action)
	await step()
	release(action)


## a bolt still on its way to the player and this close to the chest
func bolt_near(reach := WARD_REACH) -> bool:
	for bolt: Bolt in all_of("Bolt"):
		if not bolt.reflected and not bolt.is_stuck() and bolt.global_position.distance_to(player().global_position + CHEST) < reach:
			return true
	return false


## one tick of watching for bolts, warding the one that is about to hit
func ward_if_shot() -> void:
	if bolt_near() and not player().ward.is_up() and not player().ward.is_cooling_down():
		press(AbilityInputs.WARD)
	else:
		release(AbilityInputs.WARD)


func shooters_left(near: Vector2, reach: float) -> int:
	return all_of("Quiller").filter(func(node: Node) -> bool: return (node as Node2D).global_position.distance_to(near * T) < reach * T).size()


## the afterimage is in the shaft under the gate and on its way up
func ghost_in_the_column() -> bool:
	var past := player().recall.past_position() / T
	return past.x > 233.2 and past.x < 235.8 and past.y > GATE_ROW + 1.0


func play_heavy_plate(lag := RECALL_LAG) -> bool:
	if not await run_to(227.5, 1):
		return false
	hold(0)
	if not await until_landed(VENT_ROW, 227.0, 233.0) or not await stand_at(231.0):
		return false
	var vent := vent_at(234, 26)
	if not await sync_to(vent, Vent.Stage.WARN, RIDE_DELAY):
		return false
	await jump()
	hold(1)
	var pinned := func() -> bool: return cell().x > 233.0 and cell().y < GATE_ROW + 3.5 and player().velocity.y > -40.0
	for i in 120:
		steer(234.5)
		await step()
		if interrupted() or pinned.call():
			break
	if not pinned.call():
		return fail("the column never lifted to the gate")
	for i in HOVER:
		steer(235.2)
		await step()
	hold(1)
	if not await until(func() -> bool: return cell().x > 238.1, 60):
		return fail("could not leave through the window")
	hold(0)
	await slam()
	if not await until_landed(PLATE_ROW, 237.5, 239.5, 120):
		return fail("missed the plate")
	if not await until(func() -> bool: return player().fsm.current_state.state_name != &"SLAM_LAND", 30):
		return fail("stuck in the slam")
	if not ghost_in_the_column():
		return fail("the afterimage left the column before the plate was down")
	await wait(lag)
	await tap(AbilityInputs.RECALL)
	for i in 180:
		if cell().y < GATE_ROW - 1.2:
			glide_toward(239.0)
		else:
			steer(234.5)
		if player().velocity.y > 0.0:
			press("move_up")
		await step()
		if interrupted() or (i > 10 and player().is_on_floor()):
			break
	release("move_up")
	await stop()
	return landed_on(11.0, 236.0, 251.0) or fail("the recall did not carry through the gate")


func play_tunnel(delay := RIDE_DELAY) -> bool:
	if not await run_to(251.5, 1):
		return false
	hold(0)
	if not await until_landed(40.0, 251.0, 256.0, 240):
		return false
	if not await ride(vent_at(257, 39), 253.5, 1, delay, TUNNEL_ROW + 0.3, TUNNEL_ROW, 259.0, 262.5):
		return false
	var high := vent_at(264, 33)
	hold(1)
	for i in 400:
		if cell().x > 262.2:
			hold(0)
		ward_if_shot()
		await step()
		if interrupted() or high.stage() == Vent.Stage.ERUPT:
			break
	release(AbilityInputs.WARD)
	if shooters_left(Vector2(267, 23), 2.0) > 0:
		return fail("the tunnel quiller still stands")
	hold(1)
	if not await until(func() -> bool: return cell().x > 263.4, 60):
		return fail("could not step into the column")
	return await glide_up(264.5, 9.0, 10.0, 266.0, 269.8)


func play_crossfire() -> bool:
	if not await run_to(269.4, 1):
		return false
	await jump()
	hold(1)
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	for i in 400:
		press("move_up")
		ward_if_shot()
		await step()
		if interrupted() or (i > 10 and player().is_on_floor()):
			break
	release("move_up")
	release(AbilityInputs.WARD)
	if not landed_on(18.0, 300.0, 308.0):
		return fail("the glide missed the far ledge")
	return shooters_left(Vector2(304, 17), 2.0) == 0 or fail("the far quiller still stands")


## jumps straight up and dashes right at the top, over the live column, and drifts onto the next wide grate
func hop_over(row: float, from_x: float, to_x: float) -> bool:
	await jump()
	hold(0)
	await until(func() -> bool: return player().velocity.y > -HOP_APEX, 60)
	release("move_up")
	hold(1)
	press(AbilityInputs.DASH)
	await step()
	release(AbilityInputs.DASH)
	hold(0)
	await until(func() -> bool: return player().is_on_floor(), 120)
	return landed_on(row, from_x, to_x) or fail("the hop missed the grate")


## where the vent is in its period, its hiss starts at 0
func vent_beat(vent: Vent) -> int:
	return posmod(vent.tick_count() + roundi(vent.phase * vent.period_ticks()), vent.period_ticks())


## each hop leaves `lead` ticks after the wide grate it lands on began to erupt
func play_fire_walk(lead := HOP_LEAD) -> bool:
	var from := 312.0
	for c in [320, 329, 338]:
		var grate := vent_at(c - 2, 37)
		if not await stand_at(from):
			return false
		if not await until(func() -> bool: return vent_beat(grate) == grate.warn_ticks() + lead, 400):
			return false
		if not await hop_over(FIRE_ROW, c - 2.6, c + 2.6):
			return false
		from = c + HOP_STAND
	return true


func hop_to_the_exit() -> bool:
	return await hop_over(FIRE_ROW, 344.5, 350.5)
