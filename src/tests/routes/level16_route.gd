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
const HIGH_HOP_RANGE := 112.0


func _init() -> void:
	super("res://levels/level16/Level16.tscn")
	new_leg("castle front", _castle_front)
	new_leg("walls", _walls, Vector2(234.5, 6.75))
	new_leg("breach", _breach_to_the_floors, Vector2(386.5, 20.75))
	new_leg("pinned stones", play_pinned_stones, Vector2(650.5, 32.75))
	new_leg("march", _march, Vector2(776.5, 32.75))
	new_leg("ram and well", _ram_and_well, Vector2(1212.5, 23.75))
	new_leg("keep", _keep_and_camp, Vector2(1458.5, 23.75))


func _castle_front() -> bool:
	return await play_shrine() and await walk_on_to(61.5) \
			and await play_bolt_stairs() and await walk_on_to(84.5) \
			and await play_keys() and await walk_on_to(128.5) \
			and await play_crossfire() and await walk_on_to(192.5) \
			and await play_gatehouse() and await run_on_to_the_checkpoint(1, 300)


func _walls() -> bool:
	return await play_wall_walk() and await walk_on_to(322.5) \
			and await play_murder_corridor() and await walk_to_the_checkpoint()


func _breach_to_the_floors() -> bool:
	return await play_moat() and await play_breach() and await play_four_bells() and await play_one_sent_one_passed() \
			and await play_growing_bridge() and await play_burning_floors()


func _march() -> bool:
	return await play_chimney() and await play_both_at_once() and await play_with_the_wind() \
			and await play_three_shutters() and await play_race_the_gate() and await play_pounding_stone() \
			and await play_air_duel() and await play_porters_lock()


func _ram_and_well() -> bool:
	return await play_before_the_ram() and await play_rams_shadow() and await play_on_the_ram() \
			and await play_the_well() and await play_bailey()


func _keep_and_camp() -> bool:
	return await play_keep() and await play_camp()


func play_breach() -> bool:
	hold(1)
	if not await until_landed(24.0, 446.0):
		return fail("missed the floor under the cliff")
	if not await let_one_pass(Vector2(445.5, 19.5), 459.0, Vector2(461.5, 23.5)):
		return false
	if not await run_and_jump_at(474.3, 1) or not await until_landed(21.0, 476.0, 478.0):
		return fail("missed the step")
	if not await let_one_pass(Vector2(464.5, 15.5), 477.0, Vector2(481.5, 21.5)):
		return false
	hold(1)
	if not await until_landed(24.0, 478.0) or not await run_and_jump_at(479.6, 1):
		return false
	release("move_up")
	if not await until_landed(24.0, 484.0):
		return fail("did not get through the second wall")
	if not await stand_at(497.3):
		return false
	var block := nearest("CrackedBlock", Vector2(504.5, 15.5)).get_instance_id()
	var archer := quiller_near(Vector2(485.5, 23.5))
	for i in 3:
		if await jump_into_the_aim(archer, block, 4):
			return await stand_at(501.6) and await climb_by_dash(1, 17.0, 502.0, 504.0) and await run_to(507.0, 1)
	return fail("the hatch is whole")


func play_four_bells() -> bool:
	if not await stand_at(509.55) or not await answer(Vector2(520.5, 14.5)):
		return false
	if not await climb_by_dash(-1, 7.0, 507.0, 509.0) or not await answer(Vector2(520.5, 12.5)):
		return false
	if not await run_and_jump_at(508.6, 1):
		return false
	hold(1)
	await glide_until(func() -> bool: return cell().x >= 524.5, 200)
	release("move_up")
	if not await steer_to(528.8, 28.0, 528.0, 530.0):
		return fail("missed the floor past the pole")
	if not await run_and_jump_at(529.0, 1):
		return false
	hold(1)
	if not await until_landed(28.0, 532.0) or not await stand_at(534.5) or not await answer(Vector2(525.5, 16.5)):
		return false
	if not await climb_by_dash(-1, 18.0, 532.0, 534.3) or not await stand_at(534.0):
		return false
	if not await climb_by_dash(1, 8.0, 535.5, 539.0) or not await stand_at(537.0):
		return false
	return await answer(Vector2(526.5, 12.5)) and await passage(Vector2(540.5, 5.5))


func play_one_sent_one_passed() -> bool:
	hold(1)
	if not await until_landed(20.0, 542.0) or not await stand_at(555.0) or not await answer(Vector2(544.5, 17.5)):
		return false
	if not await let_one_pass(Vector2(542.5, 17.5), 555.0, Vector2(560.5, 19.5)):
		return false
	var block := nearest("CrackedBlock", Vector2(584.5, 17.5)).get_instance_id()
	for i in 3:
		if not await stand_at(569.5) or not await answer(Vector2(563.5, 13.5)):
			return false
		if not await run_to(575.3, 1) or not await hop_to(578.6):
			return fail("missed the step before the second gate")
		await until(func() -> bool: return is_shot_close(HIGH_HOP_RANGE), 200)
		await jump()
		if await until(func() -> bool: return not is_instance_id_valid(block), 60):
			break
		if interrupted() or not await run_to(572.0, -1):
			return false
	if is_instance_id_valid(block):
		return fail("the second wall is whole")
	if not await run_to(572.0, -1) or not await stand_at(569.5) or not await answer(Vector2(563.5, 13.5)):
		return false
	release("move_up")
	if not await run_to(575.3, 1) or not await hop_to(578.6):
		return false
	release("move_up")
	if not await run_and_jump_at(580.2, 1) or not await until_landed(19.0, 582.0):
		return fail("missed the step under the second gate")
	return await run_to(586.5, 1)


func play_growing_bridge() -> bool:
	if not await stand_at(586.55) or not await hop_to(590.5):
		return fail("did not get onto the rear bell")
	release("move_up")
	if not await hop_to(591.45):
		return fail("did not get down behind the rear bell")
	release("move_up")
	if not await answer(Vector2(590.5, 17.5)):
		return false
	var bridge := nearest("SwitchBarrier", Vector2(592.5, 19.5)) as SwitchBarrier
	for i in 1500:
		var end := 592.0 + bridge.length_px() / T
		hold(1 if cell().x < (629.5 if end >= 628.0 else end - 1.6) else 0)
		if is_shot_close():
			await ward()
		else:
			await step()
		if interrupted() or cell().x >= 629.0:
			break
	if not landed_on(19.0, 628.0):
		return fail("did not get across the bridge")
	if not await stand_at(628.7) or not await hop_to(635.3):
		return false
	release("move_up")
	return true


func play_burning_floors() -> bool:
	if not await run_to(644.0, 1) or not await stand_at(646.3):
		return false
	var hole := await burn_a_cell(Vector2(655.5, 14.5), 19, 640, 646)
	if hole < 0 or not await drop_through(hole + 0.5, 19.0) or not await until_landed(25.0, 638.0, 647.0):
		return fail("did not get into the left half")
	if not await stand_at(642.8):
		return false
	hole = await burn_a_cell(Vector2(638.5, 21.5), 25, 640, 645)
	if hole < 0 or not await drop_through(hole + 0.5, 25.0) or not await until_landed(33.0, 638.0, 647.0):
		return fail("did not get to the bottom")
	return await run_on_to_the_checkpoint(1, 300)


func play_pinned_stones() -> bool:
	var first := quiller_near(Vector2(660.5, 32))
	var second := quiller_near(Vector2(687.5, 28))
	var third := quiller_near(Vector2(724.5, 32))
	if not await stand_at(650.8) or not await fired(first):
		return false
	await wait(14)
	await tap_jump(8)
	if not await run_to(655.4, 1):
		return false
	await tap_jump(8)
	if not await onto_the_step(665.0, 665.9, 32.0):
		return false
	if not await fired(first):
		return false
	await tap_jump(16)
	if not await when_stuck_in(685.0) or not await run_to(698.0, 1) or not await stand_at(699.5):
		return false
	if second.is_aiming():
		if not await fired(second):
			return false
		await wait(18)
		await tap_jump(8)
		await wait(30)
	if not await fresh_draw(second):
		return false
	await wait(6)
	await tap_jump(26)
	if not await when_stuck_in(720.0) or not await run_to(722.5, 1) or not await stand_at(723.0):
		return false
	hold(1)
	await tap_jump(8)
	if not await run_to(725.6, 1):
		return false
	hold(0)
	if not await until(player().is_on_floor, 60) or not await stand_at(727.6) or not await onto_the_step(730.0, 730.6, 32.0):
		return false
	if not await fired(third):
		return false
	await tap_jump(16)
	if not await when_stuck_in(748.0):
		return false
	if not await run_to(746.5, 1):
		return false
	await tap_jump(5)
	if not await run_to(748.0, 1):
		return false
	hold(0)
	if not await stand_at(748.7):
		return false
	if not await until(func() -> bool: return is_shot_close(HOP_RANGE), 400):
		return fail("the shot does not come to the step")
	await tap_jump(8)
	if not await when_stuck_in(770.0) or not await run_to(770.9, 1):
		return false
	return await run_on_to_the_checkpoint(1, 300)


func play_chimney() -> bool:
	if not await stand_at(778.0):
		return false
	hold(1)
	await wait(6)
	await tap_jump(14)
	press("move_up")
	if not await kick_off_the_next_wall(-1) or not await kick_off_the_next_wall(1):
		return false
	await wait(8)
	await dash_up()
	await wait(3)
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor(), 60) or not landed_on(19.0, 782.0, 784.0):
		return fail("did not get onto the ledge in the chimney %s" % where())
	release("move_up")
	hold(0)
	await wait(4)
	hold(1)
	await tap_jump(12)
	await dash_up()
	if not await until(func() -> bool: return cell().y < 9.8, 40):
		return fail("the dash does not reach the lip %s" % where())
	release("move_up")
	return await steer_to(786.0, 10.0, 784.0, 788.0) or fail("did not get over the lip")


func play_both_at_once() -> bool:
	if not await run_to(788.0, 1) or not await steer_to(791.0, 20.0, 786.0, 796.0):
		return fail("did not get down into the hall %s" % where())
	var near_one := quiller_near(Vector2(788, 14))
	var far_one := quiller_near(Vector2(816, 14))
	var gate := nearest("SwitchBarrier", Vector2(817, 18)) as SwitchBarrier
	for attempt in 4:
		if gate.is_open():
			break
		if not await run_to(796.3) or not await steer_to(797.0, 23.0, 796.0, 798.0):
			return fail("did not get into the hollow %s" % where())
		await until(func() -> bool: return not near_one.is_aiming() and not far_one.is_aiming(), 200)
		await wait(150)
		if not await hop_to(801.0) or not await stand_at(803.0):
			return fail("did not get out of the hollow")
		release("move_up")
		await until_warding(gate.is_open, 260)
	if not await passage(Vector2(817, 18)) or not await run_to(824.0, 1) or not await stand_warding(831.0):
		return false
	if not await until_warding((nearest("SwitchBarrier", Vector2(847, 18)) as SwitchBarrier).is_open, 1500):
		return fail("the second pair of bells did not ring together")
	return await run_to(850.0, 1)


func play_with_the_wind() -> bool:
	if not await stand_at(856.5):
		return false
	hold(1)
	await jump()
	await until(func() -> bool: return player().velocity.y >= -20.0, 60)
	press("dash")
	await step()
	release("dash")
	if not await until(func() -> bool: return cell().y < 14.8, 30):
		return fail("the dash does not clear the pillar %s" % where())
	release("move_up")
	if not await steer_to(857.8, 15.0, 857.0, 860.0):
		return fail("did not get onto the pillar %s" % where())
	var open_over_the_pillar := func() -> bool: return gap_in(10, 857, 857) >= 0 and gap_in(10, 858, 858) >= 0
	for spot: float in [857.6, 857.2, 857.6, 858.4, 857.6, 858.4]:
		if open_over_the_pillar.call():
			break
		if not await stand_at(spot):
			return false
		await until(open_over_the_pillar, 150)
	if not open_over_the_pillar.call():
		return fail("the hole stays narrow")
	if not await stand_at(858.0) or not await climb_by_dash(1, 10.0, 859.0, 866.0):
		return false
	if not await stand_at(870.0):
		return false
	if not await until_warding((nearest("SwitchBarrier", Vector2(874, 8)) as SwitchBarrier).is_open, 1800):
		return fail("the two bells did not both ring")
	return await run_to(877.0, 1)


func play_three_shutters() -> bool:
	var third := quiller_near(Vector2(888, 9))
	var door := nearest("CrackedBlock", Vector2(917.5, 8.5)).get_instance_id()
	if not await stand_at(884.3) or not await hop_to(888.0):
		return fail("did not get onto the hut")
	release("move_up")
	if not await run_to(894.0, 1) or not await stand_warding(899.0):
		return false
	if not await let_through(third, func() -> bool: return not is_instance_id_valid(door)):
		return fail("the last door is whole")
	return await run_to(919.0, 1)


func play_race_the_gate() -> bool:
	if not await stand_warding(925.0) or not await answer(Vector2(922, 7)):
		return false
	if not await leap(928.8, 26) or not await leap(944.7, 8) or not await leap(958.7, 14):
		return false
	if not await leap(971.7, 4, 4) or not await leap(984.7, 8):
		return false
	return await run_to(997.0, 1) or fail("the race gate was shut")


func play_pounding_stone() -> bool:
	var stone := nearest("Crusher", Vector2(1021, 0)) as Crusher
	if not await stand_warding(1013.5) or not await answer(Vector2(1029, 4)):
		return false
	if not await pass_crusher(1017.0, 1025.0, stone) or not await passage(Vector2(1036, 6)):
		return false
	return await run_to(1042.0, 1)


func play_air_duel() -> bool:
	if not await run_to(1049.6, 1):
		return false
	await jump()
	if not await glide_until(func() -> bool: return landed_on(14.0, 1078.0, 1096.0)):
		return fail("did not glide to the middle tower %s" % where())
	release("move_up")
	if not await passage(Vector2(1090, 10)) or not await stand_at(1081.6) or not await hop_to(1085.0):
		return false
	release("move_up")
	if not await run_to(1095.6, 1):
		return false
	await jump()
	if not await glide_until(func() -> bool: return landed_on(24.0, 1145.0, 1157.0)):
		return fail("did not glide to the far tower %s" % where())
	release("move_up")
	await wait(2)
	if not await passage(Vector2(1157, 20)) or not await run_to(1148.4, 1) or not await hop_to(1155.8):
		return false
	release("move_up")
	return await run_to(1175.0, 1)


func play_porters_lock() -> bool:
	if not await stand_warding(1180.0) or not await ring(Vector2(1172, 15)):
		return false
	if not await passage(Vector2(1186, 21)) or not await run_to(1191.0, 1) or not await stand_at(1191.0):
		return false
	if not await ring(Vector2(1198, 15)) or not await run_to(1180.0, -1) or not await stand_at(1180.0):
		return false
	if not await ring(Vector2(1172, 15)) or not await stand_at(1182.0):
		return false
	if not await climb_by_dash(1, 15.0, 1183.0, 1186.0) or not await passage(Vector2(1186, 12)):
		return false
	return await run_to(1212.0, 1) or fail("did not get out of the lodge")


func play_before_the_ram() -> bool:
	if not await run_to(1217.0, 1) or not await until_landed(31.0, 1216.0, 1222.0):
		return fail("did not drop to the ram")
	if not await leap(1222.8, 14) or not await leap(1230.8, 14) or not await leap(1239.8, 18, 6):
		return false
	if not await run_to(1256.0, 1) or not await stand_warding(1264.0) or not await answer(Vector2(1267, 29)):
		return false
	if not await stand_at(1265.4) or not await hop_to(1272.5):
		return false
	release("move_up")
	if not await passage(Vector2(1275, 28)) or not await run_to(1277.0, 1):
		return false
	hold(1)
	if not await wall_climb(func() -> bool: return cell().y < 23.6 and player().velocity.x > 0.0, 400):
		return false
	hold(1)
	return await steer_to(1281.8, 31.0, 1280.0, 1284.0) or fail("did not get over the shaft into the pit %s" % where())


func play_rams_shadow() -> bool:
	if not await run_to(1283.6, 1) or not await steer_to(1285.5, 33.0, 1284.0, 1287.0):
		return fail("did not get into the hollow %s" % where())
	var ram := nearest("Crusher", Vector2(1327, 28)) as Crusher
	var back := func() -> float: return ram.body.global_position.x / T - 3.0
	if not await until_warding(func() -> bool: return ram.state == Crusher.State.RETURN and back.call() > 1292.0, 900):
		return fail("the ram does not pass the hollow")
	if not await hop_warding(1288.5, 31.0):
		return false
	for pit: float in [1292.0, 1300.0, 1311.0]:
		if not await stand_warding(pit - 3.0):
			return false
		if not await until_warding(func() -> bool: return back.call() > pit + 6.5, 600):
			return fail("the ram stays near the pit at %.0f" % pit)
		hold(1)
		if not await until_warding(func() -> bool: return cell().x >= pit - 0.55, 120):
			return false
		await tap_jump(6)
		if not await steer_to(pit + 5.8, 31.0, pit + 3.4, pit + 8.0):
			return fail("did not clear the pit at %.0f %s" % [pit, where()])
	hold(1)
	return await until_warding(func() -> bool: return landed_on(35.0, 1319.0, 1334.0), 600) \
			or fail("did not get down the hole %s" % where())


func play_on_the_ram() -> bool:
	if not await run_to(1337.0, 1):
		return false
	if not await wall_climb(func() -> bool: return cell().y < 23.6 and player().velocity.x > 0.0, 600):
		return false
	hold(1)
	if not await until(func() -> bool: return landed_on(24.0, 1340.0, 1344.0), 90):
		return fail("did not get onto the deck %s" % where())
	var ram := nearest("Crusher", Vector2(1396, 22)) as Crusher
	if not await run_to(1343.6, 1) or not await steer_to(1345.6, 27.0, 1344.0, 1348.0):
		return fail("did not get down to call the ram %s" % where())
	if not await until_warding(func() -> bool: return ram.state == Crusher.State.REST, 600):
		return fail("the ram does not come")
	hold(1)
	await tap_jump(14)
	if not await until(player().is_on_floor, 60):
		return false
	hold(0)
	var screen := nearest("CrackedBlock", Vector2(1366.5, 22.5)).get_instance_id()
	var bell := nearest("SwitchTarget", Vector2(1388, 17)) as SwitchTarget
	var front := quiller_near(Vector2(1390, 16))
	var rear := quiller_near(Vector2(1341, 23))
	for i in 1500:
		if cell().x >= 1398.0 and landed_on(24.0):
			break
		var near := is_shot_close(44.0)
		if is_instance_id_valid(screen) and player().is_on_floor() and is_shot_close(60.0):
			press("move_up")
			await wait(6)
			release("move_up")
		elif near:
			await ward()
		else:
			await step()
		hold(1 if cell().x > 1395.0 else 0)
		if interrupted():
			return false
	hold(0)
	if not landed_on(24.0, 1398.0) or not await hop_to(1402.6) or not landed_on(24.0, 1401.0, 1405.0):
		return fail("did not ride to the far deck %s" % where())
	release("move_up")
	return true


func play_the_well() -> bool:
	if not await run_to(1406.0, 1) or not await steer_to(1407.0, 33.0, 1404.0, 1409.0):
		return fail("did not drop to the well %s" % where())
	var archer := quiller_near(Vector2(1409, 32))
	var lid := nearest("SwitchBarrier", Vector2(1409, 15)) as SwitchBarrier
	if not await run_to(1418.0, 1) or not await stand_at(1420.2):
		return false
	for attempt in 8:
		if player().is_on_floor() and cell().y < 25.0:
			break
		if not await stand_at(1420.2) or not await fresh_draw(archer):
			return false
		await wait(17)
		await tap_jump(22)
		await until(player().is_on_floor, 120)
	if cell().y > 25.0:
		return fail("did not get onto the shot in the wall %s" % where())
	if not await answer(Vector2(1411, 29)):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y >= -20.0, 60)
	await dash_up()
	if not await until(func() -> bool: return cell().y < 14.6, 40):
		return fail("the dash does not clear the lid %s" % where())
	if not await glide_until(func() -> bool: return landed_on(15.0, 1409.0, 1421.0), 300):
		return fail("did not land on the lid %s" % where())
	release("move_up")
	await wait(2)
	if not await run_to(1418.5) or not await stand_at(1418.5):
		return false
	return await climb_by_dash(1, 7.0, 1421.0, 1425.0)


func play_bailey() -> bool:
	if not await stand_at(1424.9):
		return false
	if not await hop_to(1427.0) or not landed_on(24.0, 1425.0, 1429.0):
		return fail("did not drop to the ledge %s" % where())
	if not await leap(1428.5, 26) or not await stand_warding(1439.0):
		return false
	var low := quiller_near(Vector2(1450, 23))
	var bells: Array[SwitchTarget] = []
	for at: Vector2 in [Vector2(1431, 18), Vector2(1446, 18), Vector2(1445, 21)]:
		bells.append(nearest("SwitchTarget", at) as SwitchTarget)
	if not await until_warding(func() -> bool: return bells[0].is_on() and bells[1].is_on(), 900):
		return fail("the two high bells do not ring %s %s" % [bells[0].is_on(), bells[1].is_on()])
	for attempt in 8:
		if bells[2].is_on():
			break
		await until_warding(func() -> bool: return not low.is_aiming(), 200)
		await until_warding(low.is_aiming, 300)
		# the glide keeps him up there until the shot aimed at him arrives
		await until_warding(func() -> bool: return false, 6)
		await jump()
		await wait(3)
		await glide_until(func() -> bool: return player().is_on_floor(), 200)
	if not await until_warding(func() -> bool: return bells.all(func(bell: SwitchTarget) -> bool: return bell.is_on()), 900):
		return fail("the three bells do not all ring")
	if not await run_to(1440.0, 1) or not await leap(1440.4, 26):
		return false
	return await run_to(1459.0, 1) or fail("the bars of the bailey stay down %s" % where())


func play_keep() -> bool:
	var lift := nearest("Crusher", Vector2(1476, 2)) as Crusher
	var low := quiller_near(Vector2(1486, 25))
	var call_bell := nearest("SwitchTarget", Vector2(1483, 26)) as SwitchTarget
	var lid_bell := nearest("SwitchTarget", Vector2(1481, 26)) as SwitchTarget
	if not await run_to(1464.0) or not await drop_through(1465.5, 24.0) or not await until(player().is_on_floor, 120):
		return fail("did not drop into the keep %s" % where())
	if not await stand_warding(1472.0) or not await until_warding(call_bell.is_on, 900):
		return fail("the call bell is silent")
	# the stone falls only on someone under it
	if not await run_to(1475.0, 1) or not await run_to(1470.5, -1):
		return false
	hold(0)
	if not await until_warding(func() -> bool: return lift.state == Crusher.State.REST, 300) or not await run_to(1472.6, 1) \
			or not await hop_to(1476.0) or not landed_on(30.0, 1474.0, 1479.0):
		return fail("missed the stone %s" % where())
	# a hop just before the lock sends the shot down through the bell
	for draw in 4:
		if lid_bell.is_on():
			break
		await until_warding(func() -> bool: return not low.is_aiming(), 200)
		await until_warding(low.is_aiming, 300)
		await until_warding(func() -> bool: return false, 19)
		await jump()
		await wait(3)
		await until_warding(func() -> bool: return player().is_on_floor(), 200)
		release("move_up")
	# the next archer's shots ring the leaves on their way back, the stone never waits
	if not await until_warding(func() -> bool: return cell().y < 6.6, 900) or not await run_to(1481.0, 1):
		return fail("the stone did not carry him up %s" % where())
	await until(player().is_on_floor, 120)
	return await _break_the_great_door() and await run_to(1498.0, 1) and await hop_to(1501.0) \
			and await run_to(1505.0, 1) or fail("stuck at the great door %s" % where())


func play_camp() -> bool:
	if not await run_to(1513.5, 1):
		return false
	hold(1)
	await jump()
	await wait(6)
	await glide_until(func() -> bool: return level.is_completed() or player().is_on_floor(), 900)
	if not level.is_completed():
		await run_to(1613.5, 1)
	return await until(func() -> bool: return level.is_completed(), 600) or fail("never reached the exit %s" % where())


## the shot aimed at him flies on into the door once he jumps over it, lower from further back
func _break_the_great_door() -> bool:
	var archer := quiller_near(Vector2(1485, 6))
	for row: int in [4, 5]:
		var block := nearest("CrackedBlock", Vector2(1502, row)).get_instance_id()
		if not await stand_warding(1489.0 if row == 4 else 1495.0):
			return false
		var broke := false
		for draw in 4:
			broke = await jump_into_the_aim(archer, block, 28)
			if broke:
				break
		if not broke:
			return fail("the great door holds at row %d" % row)
	return true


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
