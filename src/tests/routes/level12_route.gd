extends "res://tests/routes/level12_summit.gd"
## Level 12 "Summit"

const DASH_DELAY := 4
const WALL_DELAY := 4
const HOUND_DELAY := 6
const CHARGE_AT := 282.0
const RELAY_STAND := 60


func _init() -> void:
	super("res://levels/level12/Level12.tscn")
	leg("to the last flag", _to_the_last_flag)
	leg("last climb", _last_climb, Vector2(414.5, 79))
	new_leg("masts and ball", _masts_and_ball, Vector2(676.5, -15))
	new_leg("door and leaf", _door_and_leaf, Vector2(544.5, -171))
	new_leg("eye and breath", _eye_and_breath, Vector2(692.5, -70))
	new_leg("flute and nest", _flute_and_nest, Vector2(822.5, -140))
	new_leg("gale", play_gale, Vector2(851.5, -226))
	new_leg("crown", _crown, Vector2(680.5, -230))
	new_leg("shadow", play_shadow, Vector2(662.5, -338))


func _to_the_last_flag() -> bool:
	if not await play_dash_and_glide() or not await walk_on_to(52.5):
		return false
	if not await play_spring_and_rail() or not await walk_on_to(134.5):
		return false
	if not await play_crate_and_plate() or not await walk_on_to(172.5):
		return false
	if not await play_storm_room() or not await walk_on_to(244.5):
		return false
	if not await play_bull_pit_and_hound() or not await walk_on_to(322.5):
		return false
	return await play_relay() and await walk_to_the_checkpoint()


func _last_climb() -> bool:
	if not await play_spring_launch(419.5, 77.0, 429.5, 434.3) or not await land_on_the_face():
		return false
	if not await walk_on_to(441.5) or not await play_wall(452.5, WALL_DELAY):
		return false
	if not await walk_on_to(470.5) or not await play_updraft(475.5, 479.5, 51.0, 45.0, 484.0):
		return false
	return await walk_on_to(490.5) and await play_rail_and_column() and await play_lee() and await climb_out_of_the_chamber() \
			and await fly_through_the_window() and await ride_home_on_the_left_gust() and await climb_to_the_masts() and await run_to(676.5)


func _masts_and_ball() -> bool:
	return await play_masts() and await play_ball() and await walk_to_the_checkpoint()


func _door_and_leaf() -> bool:
	return await play_door() and await play_leaf() and await run_to(692.5)


func _eye_and_breath() -> bool:
	return await play_eye() and await play_breath() and await walk_to_the_checkpoint()


func _flute_and_nest() -> bool:
	return await play_flute() and await play_upper_flute() and await play_nest() and await play_upper_breath() and await walk_to_the_checkpoint()


func _crown() -> bool:
	return await play_lower_crown() and await play_storey_floor() and await play_upper_crown() \
			and await stand_at(662.5)


func play_storm_room() -> bool:
	if not await play_wall(184.5, WALL_DELAY) or not await walk_on_to(202.5):
		return false
	if not await play_updraft(207.5, 211.5, 78.0, 72.0, 216.0) or not await walk_on_to(222.5):
		return false
	return await play_wall(226.5, WALL_DELAY)


func play_bull_pit_and_hound(delay := HOUND_DELAY) -> bool:
	return await play_bull_pit() and await walk_on_to(293.5) and await play_hound(delay)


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
