extends LevelRoute
## Level 17 "Cinderdeep": the vent moves the route legs are made of.

const FLOOR := 44.0
const RIDE_DELAY := 14
const WELL_LEAD := 60
const CRUSHER_SLACK := 30


func vent_at(cell_x: float, cell_y: float) -> Vent:
	return nearest("Vent", Vector2(cell_x, cell_y)) as Vent


## waits until the vent's beat enters `stage` and then `delay` more ticks
func sync_to(vent: Vent, stage: int, delay := 0) -> bool:
	await until(func() -> bool: return vent.stage() != stage, 400)
	if not await until(func() -> bool: return vent.stage() == stage, 400):
		return fail("the vent never reached its beat")
	await wait(delay)
	return deaths == 0


## a glider brakes hard, so a dead zone is enough
func glide_toward(target_x: float) -> void:
	var vx := player().velocity.x
	var dx := target_x - (cell().x + vx * absf(vx) / 16000.0)
	hold(1 if dx > 0.4 else (-1 if dx < -0.4 else 0))


## in the air over a column: glide up it, head for the ledge once above turn_row
func glide_up(column_x: float, turn_row: float, ledge_row: float, ledge_from: float, ledge_to: float) -> bool:
	var turned := false
	for i in 300:
		press("move_up")
		turned = turned or cell().y < turn_row
		if turned:
			glide_toward((ledge_from + ledge_to) * 0.5)
		else:
			steer(column_x)
		await step()
		if interrupted() or (i > 10 and player().is_on_floor()):
			break
	release("move_up")
	await stop()
	return landed_on(ledge_row, ledge_from, ledge_to) or not is_instance_valid(level) or level.is_completed() or fail("the column missed the ledge")


## jumps off the floor next to a vent when its beat says so, heading for the column
func ride(vent: Vent, stand_x: float, direction: int, delay: int, turn_row: float, ledge_row: float, ledge_from: float, ledge_to: float) -> bool:
	if not await stand_at(stand_x) or not await sync_to(vent, Vent.Stage.WARN, delay):
		return false
	return await launch(vent, direction, turn_row, ledge_row, ledge_from, ledge_to)


func launch(vent: Vent, direction: int, turn_row: float, ledge_row: float, ledge_from: float, ledge_to: float) -> bool:
	await jump()
	hold(direction)
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	return await glide_up(vent.global_position.x / T, turn_row, ledge_row, ledge_from, ledge_to)


## where the crusher is in its cycle, 0 when it starts to fall
func crusher_beat(crusher: Crusher) -> int:
	var total := crusher.period_ticks()
	return posmod(crusher.tick_count() + roundi(crusher.phase * total) + crusher.warn_ticks(), total)


## the next beat of the vent on which the crusher is not at `bad_beat` of its cycle, the one that blocks the ride
func sync_clear_of(vent: Vent, crusher: Crusher, bad_beat: int, delay: int) -> bool:
	for beat in 4:
		if not await sync_to(vent, Vent.Stage.WARN, delay):
			return false
		var off := posmod(crusher_beat(crusher) - delay - bad_beat, crusher.period_ticks())
		if mini(off, crusher.period_ticks() - off) > CRUSHER_SLACK:
			return true
	return fail("no beat of the vent clear of the crusher")


## runs off a ledge and glides to a landing
func glide_across(edge_x: float, row: float, from_x: float, to_x: float) -> bool:
	if not await run_to(edge_x, 1):
		return false
	await jump()
	hold(1)
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	for i in 700:
		press("move_up")
		glide_toward((from_x + to_x) * 0.5)
		await step()
		if interrupted() or (i > 10 and player().is_on_floor()):
			break
	release("move_up")
	return landed_on(row, from_x, to_x) or fail("the glide missed the landing")


func play_first_ledge(delay := RIDE_DELAY) -> bool:
	var vent := vent_at(20, FLOOR - 1)
	if not await ride(vent, 16.5, 1, delay, 35.5, 37.0, 22.0, 35.0):
		return false
	return await glide_across(33.5, 38.0, 47.0, 59.0)


func play_staircase(delay := RIDE_DELAY) -> bool:
	if not await ride(vent_at(62, FLOOR - 7), 58.5, 1, delay, FLOOR - 15.5, FLOOR - 14.0, 64.0, 74.0):
		return false
	if not await ride(vent_at(76, FLOOR - 15), 72.5, 1, delay, FLOOR - 23.5, FLOOR - 22.0, 78.0, 85.0):
		return false
	return await ride(vent_at(88, FLOOR - 23), 84.5, 1, delay, FLOOR - 31.5, FLOOR - 30.0, 90.0, 97.0)


func slam() -> void:
	press("slam")
	await step()
	release("slam")


## steps off the rim so that the slam lands during the warn beat, then glides from the ceiling onto the far rim
func play_well(lead := WELL_LEAD) -> bool:
	var vent := vent_at(112, FLOOR - 1)
	var crusher := nearest("Crusher", Vector2(116, 5)) as Crusher
	if not await stand_at(109.5):
		return false
	await sync_to(vent, Vent.Stage.WARN)
	await wait(vent.period_ticks() - lead)
	hold(1)
	await until(func() -> bool: return cell().x > 111.2, 30)
	hold(0)
	await until(func() -> bool: return player().velocity.y > 100.0, 30)
	await slam()
	await until(func() -> bool: return player().velocity.y < -200.0, 240)
	for i in 240:
		glide_toward(114.8)
		if player().velocity.y > 0.0:
			press("move_up")
		await step()
		if interrupted() or (i > 10 and player().is_on_floor()):
			break
	release("move_up")
	await stop()
	if not landed_on(FLOOR - 30.0, 114.0, 115.6):
		return fail("the slam launch missed the rim")
	await until(func() -> bool: return crusher.state != Crusher.State.IDLE, 400)
	if not await until(func() -> bool: return crusher.state == Crusher.State.IDLE, 400):
		return fail("the crusher never rested")
	return await run_to(121.0, 1) or fail("stopped under the crusher")


## waits out one beat of the hazard and crosses to the next safe spot as it rests
func cross_when_idle(idle: Callable, to_x: float) -> bool:
	await until(func() -> bool: return not idle.call(), 400)
	if not await until(idle, 400):
		return fail("the hazard never rested")
	return await stand_at(to_x)


func play_gate() -> bool:
	var crushers := all_of("Crusher").filter(func(node: Node) -> bool: return node.global_position.x > 127.0 * T and node.global_position.x < 146.0 * T)
	var vents := all_of("Vent").filter(func(node: Node) -> bool: return node.global_position.x > 127.0 * T and node.global_position.x < 146.0 * T)
	var first_crusher := crushers[0] as Crusher
	var second_crusher := crushers[1] as Crusher
	var first_vent := vents[0] as Vent
	var second_vent := vents[1] as Vent
	if not await stand_at(127.5):
		return false
	var steps: Array[Array] = [
		[func() -> bool: return first_crusher.state == Crusher.State.IDLE, 132.0],
		[func() -> bool: return first_vent.stage() == Vent.Stage.IDLE, 137.0],
		[func() -> bool: return second_crusher.state == Crusher.State.IDLE, 141.0],
		[func() -> bool: return second_vent.stage() == Vent.Stage.IDLE, 146.0],
	]
	for step_at in steps:
		if not await cross_when_idle(step_at[0], step_at[1]):
			return false
	return true


func play_span_to_pillar(delay := RIDE_DELAY) -> bool:
	if not await run_to(146.0, 1) or not await glide_across(148.5, FLOOR - 8.0, 154.0, 158.0):
		return false
	var crusher := nearest("Crusher", Vector2(165, 7)) as Crusher
	var vent := vent_at(160, FLOOR - 9)
	if not await stand_at(157.5) or not await sync_clear_of(vent, crusher, 204, delay):
		return false
	return await launch(vent, 1, FLOOR - 15.5, FLOOR - 8.0, 167.0, 171.5)


func play_span_to_ledge(delay := RIDE_DELAY) -> bool:
	var crusher := nearest("Crusher", Vector2(179, 7)) as Crusher
	var vent := vent_at(173, FLOOR - 9)
	if not await stand_at(169.5) or not await sync_clear_of(vent, crusher, 54, delay):
		return false
	return await launch(vent, 1, FLOOR - 15.0, FLOOR - 12.0, 184.0, 196.0)


func play_drop() -> bool:
	if not await run_to(197.5, 1):
		return false
	hold(0)
	return await until_landed(FLOOR, 197.0, 206.0) and await stand_at(200.5)


func play_chimney_low(delay := RIDE_DELAY) -> bool:
	if not await walk_on_to(205.5):
		return false
	if not await ride(vent_at(215, FLOOR - 1), 213.0, 1, delay, FLOOR - 8.0, FLOOR - 6.0, 209.5, 211.5):
		return false
	if not await walk_on_to(210.5):
		return false
	return await ride(vent_at(207, FLOOR - 7), 210.5, -1, delay, FLOOR - 17.0, FLOOR - 14.0, 213.0, 215.5)


func play_chimney_high(delay := RIDE_DELAY) -> bool:
	if not await stand_at(214.5):
		return false
	if not await ride(vent_at(217, FLOOR - 15), 214.5, 1, delay, FLOOR - 25.0, FLOOR - 22.0, 209.0, 211.5):
		return false
	return await ride(vent_at(207, FLOOR - 23), 210.5, -1, delay, FLOOR - 33.0, FLOOR - 30.0, 213.0, 218.0)
