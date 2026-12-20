extends "res://tests/routes/level12_moves.gd"
## Level 12 "Summit"

const DASH_DELAY := 4
const WALL_DELAY := 4
const HOUND_DELAY := 6
const CHARGE_AT := 282.0
const RELAY_STAND := 60


func _init() -> void:
	super("res://levels/level12/Level12.tscn")
	leg("dash and glide", _dash_and_glide)
	leg("spring and rail", _spring_and_rail, Vector2(52.5, 99))
	leg("crate and plate", _crate_and_plate, Vector2(134.5, 87))
	leg("storm wall", _storm_wall, Vector2(172.5, 87))
	leg("updraft", _updraft, Vector2(202.5, 87))
	leg("second wall", _second_wall, Vector2(222.5, 71))
	leg("bull pit", _bull_pit, Vector2(244.5, 71))
	leg("hound", _hound, Vector2(293.5, 71))
	leg("relay", _relay, Vector2(322.5, 71))
	leg("spring climb", _spring_climb, Vector2(414.5, 79))
	leg("face wall", _face_wall, Vector2(441.5, 60))
	leg("face updraft", _face_updraft, Vector2(470.5, 60))
	leg("summit", _summit, Vector2(490.5, 44))


func _dash_and_glide() -> bool:
	return await play_dash_and_glide() and await walk_to_the_checkpoint()


func _spring_and_rail() -> bool:
	return await play_spring_and_rail() and await walk_to_the_checkpoint()


func _crate_and_plate() -> bool:
	return await play_crate_and_plate() and await walk_to_the_checkpoint()


func _storm_wall() -> bool:
	return await play_wall(184.5, WALL_DELAY) and await walk_to_the_checkpoint()


func _updraft() -> bool:
	return await play_updraft(207.5, 211.5, 78.0, 72.0, 216.0) and await walk_to_the_checkpoint()


func _second_wall() -> bool:
	return await play_wall(226.5, WALL_DELAY) and await walk_to_the_checkpoint()


func _bull_pit() -> bool:
	return await play_bull_pit() and await walk_to_the_checkpoint()


func _hound() -> bool:
	return await play_hound() and await walk_to_the_checkpoint()


func _relay() -> bool:
	return await play_relay() and await walk_to_the_checkpoint()


func _spring_climb() -> bool:
	return await play_spring_launch(419.5, 77.0, 429.5, 434.3) and await land_on_the_face() and await walk_to_the_checkpoint()


func _face_wall() -> bool:
	return await play_wall(452.5, WALL_DELAY) and await walk_to_the_checkpoint()


func _face_updraft() -> bool:
	return await play_updraft(475.5, 479.5, 51.0, 45.0, 484.0) and await walk_to_the_checkpoint()


func _summit() -> bool:
	return await play_rail_and_column() and await run_on_to_the_checkpoint(1)


func play_dash_and_glide(delay := DASH_DELAY) -> bool:
	if not await run_to(16.0):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await wait(delay)
	await dash(1)
	await wait(9)
	if not await glide_until(func() -> bool: return player().abilities.is_dash_charged()):
		return fail("missed the crystal")
	await dash(1)
	await wait(9)
	return await glide_until(func() -> bool: return player().is_on_floor()) or fail("missed the far ledge")


func play_spring_and_rail() -> bool:
	if not await play_spring_launch(59.5, 97.0, 69.5, 74.3):
		return false
	return await ride_the_rail(nearest("RailHook", Vector2(86, 75)), 79.0, 101.0, 126.0)


func play_crate_and_plate() -> bool:
	if not await run_and_jump_at(137.5, 1) or not await run_to(145.0, 1):
		return false
	var crate: HookCrate = nearest("HookCrate", Vector2(140, 87))
	await until(func() -> bool: return player().is_on_floor(), 60)
	await run_to(145.6, -1)
	await stop(6)
	if not await shoot(crate.global_position) or not await until(func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.x / T > 141.0, 200):
		return fail("the crate did not come")
	await let_go()
	await wait(4)
	if not await hop_to(crate.global_position.x / T) or not landed_on(86.0, crate.global_position.x / T - 1.2, crate.global_position.x / T + 1.2):
		return fail("missed the crate")
	hold(1)
	await jump()
	if not await until(func() -> bool: return player().is_on_floor() and cell().y < 83.0, 60):
		return fail("missed the shelf")
	await run_to(149.8, 1)
	await stop(8)
	await jump()
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	await slam()
	await until(func() -> bool: return level.find_children("*", "SwitchPlate", true, false)[0].is_on(), 60)
	hold(-1)
	await until(func() -> bool: return cell().x < 148.4, 60)
	await stop(14)
	for i in 40:
		hold(-1 if i % 12 < 5 else 0)
		await step()
		if not player().is_on_floor():
			break
	return await steer_to(crate.global_position.x / T, 86.0, crate.global_position.x / T - 1.2, crate.global_position.x / T + 1.2) or fail("missed the crate on the way down")


func play_bull_pit(charge_at := CHARGE_AT) -> bool:
	var ram: Ram = nearest("Ram", Vector2(264, 79))
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().y > 79.0, 120):
		return fail("missed the pit")
	if not await run_and_jump_at(260.0, 1) or not await until(func() -> bool: return player().is_on_floor(), 60):
		return fail("missed the hop over the ram")
	if not await run_to(288.6, 1):
		return false
	hold(0)
	if not await until(func() -> bool: return ram.global_position.x / T > charge_at, 200):
		return fail("the ram did not charge")
	await jump()
	if not await until(func() -> bool: return player().velocity.y > 0.0, 60):
		return false
	press("move_up")
	await slam()
	if not await glide_until(func() -> bool: return cell().y < 72.5, 90):
		return fail("the bounce was too low")
	hold(1)
	var landed := await glide_until(func() -> bool: return player().is_on_floor(), 120)
	return landed and landed_on(72.0, 290.0) or fail("missed the ledge")


func play_hound(delay := HOUND_DELAY) -> bool:
	var hound: Hound = nearest("Hound", Vector2(304, 71))
	hold(1)
	if not await until(func() -> bool: return hound.fsm.current_state.state_name == &"CROUCH", 200):
		return fail("the hound did not crouch")
	await wait(delay)
	await dash(1)
	return await until(func() -> bool: return cell().x > 308.0, 60)


func play_relay(stand := RELAY_STAND) -> bool:
	if not await run_to(346.2, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await dash(1)
	if not await until(func() -> bool: return player().is_on_floor(), 120) or not landed_on(72.0, 361.0):
		return fail("missed the island")
	if not await run_to(365.0, 1):
		return false
	await stop(10)
	await jump()
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	await slam()
	if not await until(func() -> bool: return player().is_on_floor() and cell().y > 79.0, 120):
		return fail("the floor did not break")
	if not await run_to(376.5, 1):
		return false
	await stop(stand)
	hold(1)
	if not await run_to(380.2, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	if not await glide_until(func() -> bool: return player().is_on_floor(), 300) or not landed_on(80.0, 399.0):
		return fail("missed the gate ledge")
	hold(1)
	return await until(func() -> bool: return cell().x > 406.0, 600) or fail("the gate stayed shut")


func land_on_the_face() -> bool:
	hold(1)
	if not await glide_until(func() -> bool: return cell().x > 440.0):
		return fail("drifted off the face")
	hold(0)
	return await glide_until(func() -> bool: return player().is_on_floor(), 200) and landed_on(61.0, 438.0) or fail("missed the first ledge")


func play_rail_and_column() -> bool:
	if not await run_to(495.5, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	if not await ride_the_rail(nearest("RailHook", Vector2(506, 41)), 500.0, 521.0, 530.0) or not landed_on(45.0, 526.0):
		return false
	return await play_updraft(540.5, 544.5, 35.0, 29.0, 549.0)
