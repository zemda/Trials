extends "res://tests/routes/level16_moves.gd"
## Level 16 "Rampart"

const PIT_WALL_STAND := 79.3
const ISLAND_GLIDE_END := 154.5
const SHAFT_WALL_STAND := 221.3
const PIT_TOP_ROW := 26.3
const SHAFT_TOP_ROW := 12.3
const PIT_LAST_RUNG := 28.3
const SHAFT_LAST_RUNG := 15.8
const MOAT_EDGE := 404.3
const MOAT_RUN_UP := 402.0
const LULL_DELAY := 10
const GUST_DELAY := 20
const CRUSHER_DELAY := 40
const RECALL_DELAY := 9


func _init() -> void:
	super("res://levels/level16/Level16.tscn")
	leg("shrine", _shrine)
	leg("bolt stairs", _bolt_stairs, Vector2(61.5, 20.75))
	leg("keys", _keys, Vector2(84.5, 20.75))
	leg("crossfire", _crossfire, Vector2(128.5, 18.75))
	leg("gatehouse", _gatehouse, Vector2(192.5, 20.75))
	leg("wall walk", _wall_walk, Vector2(234.5, 6.75))
	leg("murder corridor", _murder_corridor, Vector2(322.5, 6.75))
	leg("moat", _moat, Vector2(386.5, 20.75))


func _shrine() -> bool:
	return await play_shrine() and await walk_to_the_checkpoint()


func _bolt_stairs() -> bool:
	return await play_bolt_stairs() and await walk_to_the_checkpoint()


func _keys() -> bool:
	return await play_keys() and await walk_to_the_checkpoint()


func _crossfire() -> bool:
	return await play_crossfire() and await walk_to_the_checkpoint()


func _gatehouse() -> bool:
	return await play_gatehouse() and await run_on_to_the_checkpoint(1, 300)


func _wall_walk() -> bool:
	return await play_wall_walk() and await walk_to_the_checkpoint()


func _murder_corridor() -> bool:
	return await play_murder_corridor() and await walk_to_the_checkpoint()


func _moat() -> bool:
	return await play_moat() and await run_on_to_the_checkpoint(1, 300)


func respawn_at(index: int) -> void:
	await super(index)
	player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.WARD))


func play_shrine(ward_range := WARD_RANGE) -> bool:
	var archer := quiller_near(Vector2(44.5, 19))
	if not await run_and_jump_at(26.6, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 29.0) or not await stand_at(31.0) or not await ward_the_bolt(ward_range):
		return false
	if not await until(func() -> bool: return not is_instance_valid(archer) or archer.is_queued_for_deletion(), 120):
		return fail("the quiller stands")
	if not await run_and_jump_at(32.8, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 42.0, 44.0):
		return fail("missed the floor past the pit")
	if not await run_and_jump_at(43.0, 1) or not await until_landed(19.0, 44.0, 56.5):
		return fail("missed the rampart")
	return await run_to(58.0, 1) and await until_landed(22.0, 57.0)


## climbs to the last rung below the pit's lip and baits once more, true when that peg lands where a hop reaches it
func play_bolt_stairs_top_bait(lead := BAIT_LEAD) -> bool:
	hold(1)
	if not await until_landed(35.0, 66.0) or not await stand_at(PIT_WALL_STAND):
		return false
	var archer := quiller_near(Vector2(66.5, 35))
	return await climb_on_pegs(archer, PIT_WALL_STAND, PIT_LAST_RUNG, BAIT_LEAD) and await bait_a_reachable_peg(archer, lead)


## climbs to the last rung below the shaft's ledge and baits once more, true when that peg lands where a hop reaches it
func play_gatehouse_top_bait(lead := BAIT_LEAD) -> bool:
	if not await run_and_jump_at(205.2, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 210.0) or not await stand_at(SHAFT_WALL_STAND):
		return false
	var archer := quiller_near(Vector2(209.5, 19))
	return await climb_on_pegs(archer, SHAFT_WALL_STAND, SHAFT_LAST_RUNG, BAIT_LEAD) and await bait_a_reachable_peg(archer, lead)


func play_bolt_stairs(lead := BAIT_LEAD) -> bool:
	hold(1)
	if not await until_landed(35.0, 66.0):
		return fail("missed the pit floor")
	if not await stand_at(PIT_WALL_STAND):
		return false
	if not await climb_on_pegs(quiller_near(Vector2(66.5, 35)), PIT_WALL_STAND, PIT_TOP_ROW, lead):
		return false
	await jump()
	hold(1)
	return await until_landed(22.0, 80.0)


func play_keys(ward_range := WARD_RANGE) -> bool:
	if not await run_and_jump_at(96.4, 1):
		return false
	hold(1)
	if not await glide_until(func() -> bool: return is_shot_close(ward_range), 200):
		return fail("no bolt while gliding")
	await ward()
	await glide_until(func() -> bool: return player().is_on_floor(), 200)
	if not await until_landed(22.0, 113.0) or not await run_and_jump_at(119.0, 1):
		return false
	hold(1)
	return await until_landed(20.0, 120.0, 124.0)


func play_crossfire() -> bool:
	hold(1)
	if not await until_warding(func() -> bool: return landed_on(22.0, 131.0) and cell().x >= 140.5, 300):
		return false
	await jump()
	hold(1)
	await glide_until(func() -> bool: return cell().x >= ISLAND_GLIDE_END, 200)
	if not await steer_warding(159.5, 22.0, 157.0, 161.0):
		return fail("missed the island")
	if not await stand_at(158.8):
		return false
	var spitter := level.find_child("Spitter*", true, false)
	var archer := quiller_near(Vector2(174.5, 20))
	var fallen := func() -> bool:
		return (not is_instance_valid(spitter) or spitter.is_queued_for_deletion()) and (not is_instance_valid(archer) or archer.is_queued_for_deletion())
	for i in 6:
		if fallen.call():
			break
		if not await ward_the_bolt():
			return false
		await until(func() -> bool: return fallen.call() or not flying_shots().is_empty(), 150)
	if not await run_and_jump_at(160.6, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 169.0) or not await run_and_jump_at(172.9, 1):
		return false
	hold(1)
	return await until_landed(22.0, 178.0)


func play_gatehouse(lead := BAIT_LEAD) -> bool:
	if not await run_and_jump_at(205.2, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 210.0) or not await stand_at(SHAFT_WALL_STAND):
		return false
	if not await climb_on_pegs(quiller_near(Vector2(209.5, 19)), SHAFT_WALL_STAND, SHAFT_TOP_ROW, lead):
		return false
	await jump()
	hold(1)
	if not await until_landed(8.0, 222.0):
		return fail("missed the ledge")
	await stop()
	return await ward_the_bolt()


func play_wall_walk(lull_delay := LULL_DELAY, gust_delay := GUST_DELAY) -> bool:
	if not await stand_at(248.6):
		return false
	await wind_turns(wind_near(Vector2(254, 5)), false, lull_delay)
	if not await run_and_jump_at(249.3, 1):
		return false
	hold(1)
	if not await until_landed(8.0, 258.0) or not await stand_at(266.5):
		return fail("missed the far side of the first cut")
	var archer := quiller_near(Vector2(279.5, 4))
	if not await hop_warding(271.0, 8.0):
		return fail("did not get over the merlon")
	if not await until_warding(func() -> bool: return not is_instance_valid(archer) or archer.is_queued_for_deletion(), 300):
		return fail("the tower quiller stands")
	if not await run_and_jump_at(276.4, 1):
		return false
	hold(1)
	if not await until_landed(5.0, 278.0, 282.0) and not await until_landed(8.0, 282.0):
		return fail("did not get over the tower")
	if not await stand_at(292.6):
		return false
	await wind_turns(wind_near(Vector2(300, 5)), true, gust_delay)
	if not await run_and_jump_at(293.3, 1):
		return false
	hold(1)
	await glide_until(func() -> bool: return cell().x >= 308.0, 300)
	return await steer_warding(318.0, 8.0, 314.0, 326.0)


func play_murder_corridor(delay := CRUSHER_DELAY) -> bool:
	hold(1)
	if not await until_landed(31.0, 328.0, 332.0, 300):
		return fail("missed the corridor floor")
	if not await pass_crusher(336.0, 341.0, crusher_near(Vector2(339, 27))):
		return false
	if not await dash_under_pair(345.3, 351.0, crusher_near(Vector2(347, 27)), delay):
		return false
	if not await pass_crusher(354.0, 359.0, crusher_near(Vector2(357, 27))):
		return false
	if not await dash_under_pair(363.3, 369.0, crusher_near(Vector2(365, 27)), delay):
		return false
	if not await stand_warding(379.5):
		return false
	for ledge in [[377.6, 28.0], [380.6, 25.0], [384.0, 22.0]]:
		if not await hop_warding(ledge[0], ledge[1]):
			return fail("missed the step at row %d" % ledge[1])
	return true


func play_moat(delay := RECALL_DELAY) -> bool:
	var archer := quiller_near(Vector2(394.5, 10))
	hold(1)
	if not await until_warding(func() -> bool: return cell().x >= MOAT_RUN_UP - 1.5, 200) or not await stand_warding(MOAT_RUN_UP):
		return false
	var peg := await bait_by_recall(archer, MOAT_EDGE, delay)
	if peg == null:
		return fail("no peg in the far wall")
	if not await until_warding(func() -> bool: return player().is_on_floor(), 60) or not await run_and_jump_at(MOAT_EDGE, 1):
		return false
	hold(1)
	await until_warding(func() -> bool: return player().velocity.y >= 0.0, 60)
	await dash(1)
	await until_warding(func() -> bool: return player().is_on_floor(), 90)
	if not landed_on(peg_row(peg), 415.0, 417.0):
		return fail("missed the peg")
	await step()
	await jump()
	await until_warding(func() -> bool: return player().velocity.y >= -60.0, 60)
	await dash_up()
	hold(1)
	return await until_landed(11.0, 418.0)
