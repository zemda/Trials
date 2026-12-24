extends "res://tests/routes/level11_deep_moves.gd"
## Level 11 "Rime"

const HOOK_BODY := Vector2(8, 2.5)
const PIT_SPACING := 20.0
const FLOOR_ROWS: Array[int] = [-8, -1, 6, 13, 20]
## plate that stays down and opens lids of the shaft, by the leg that presses it
const LID_PLATES := {3: Vector2(358.8, 56), 4: Vector2(228.8, 108)}

var door_margin := -1


func _init() -> void:
	super("res://levels/level11/Level11.tscn")
	leg("shrine to the echo", _old_way)
	new_leg("floors, matador and press", _down, Vector2(293.5, -8))
	new_leg("backs, dive, mount and ride", _backs, Vector2(481.5, 10))
	new_leg("plumb line, echoes and pits", _ice, Vector2(364.5, 56))
	new_leg("hunt, pack and drum", _hunt, Vector2(324.5, 91))
	new_leg("sleepers, cull and two weights", _herd, Vector2(396.5, 72))
	new_leg("pair and shot", _pair, Vector2(446.5, 109))


func _old_way() -> bool:
	return await play_shrine() and await _bridge_plate_and_chasm() and await _launches() and await _steps_bounce_and_icefall() and await _echo()


func _down() -> bool:
	if not await _floors() or not await play_three_floors():
		return false
	return await play_matador() and await play_press() and await walk_to_the_checkpoint()


func _backs() -> bool:
	return await play_backs() and await play_dive() and await play_mount() and await play_ride()


## the ride ends on the far side of the flag, the plate behind it opens the lids
func _ice() -> bool:
	if not await stand_at(358.8) or not await smash(5):
		return fail("plumb: the plate behind the ride")
	if not (await play_plumb_line() and await play_against_myself() and await play_fetch_the_step()):
		return false
	# the flag is passed on the way, the leg ends on it
	return await stand_at(324.5)


func _hunt() -> bool:
	return await play_hunt() and await play_pack_ladder() and await play_drum() and await walk_to_the_checkpoint()


func _herd() -> bool:
	if not await play_sleepers() or not await play_way_in() or not await play_cull():
		return false
	return await play_two_weights() and await walk_to_the_checkpoint()


func _pair() -> bool:
	return await play_pair() and await play_shot()


## a checkpoint after the shrine is only ever reached with the slam in hand and the plates on the way down
func respawn_at(index: int) -> void:
	if index > 0:
		player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.SLAM))
		await release_inputs()
		for leg_index: int in LID_PLATES:
			if index > leg_index:
				player().teleport(LID_PLATES[leg_index] * T)
				player().velocity = Vector2.ZERO
				await physics_frames(30)
	await super(index)


func _bridge_plate_and_chasm() -> bool:
	if not await play_bridge() or not await walk_on_to(48.5) or not await play_plate():
		return false
	return await walk_on_to(79.5) and await play_chasm() and await walk_on_to(110.5)


func _launches() -> bool:
	if not await play_first_launch() or not await walk_on_to(129.5):
		return false
	if not await play_launch(133.5, 1, 4, 125.0) or not await walk_on_to(126.5):
		return false
	return await play_launch(122.5, -1, -16, 131.0) and await walk_on_to(146.5)


func _steps_bounce_and_icefall() -> bool:
	if not await play_step() or not await walk_on_to(174.5) or not await play_step(162.3, 1):
		return false
	if not await walk_on_to(193.5) or not await play_bounce() or not await walk_on_to(210.5):
		return false
	return await play_icefall() and await walk_on_to(260.5)


func _echo() -> bool:
	return await play_echo() and await walk_to_the_checkpoint()


func _floors() -> bool:
	if not await play_floors(4):
		return false
	# no walking back, the hound comes down the same slot
	return await play_launch(319.5, 1, -2, 322.5) and await walk_on_to(325.5)


func walk_on_to(cell_x: float) -> bool:
	return await stand_at(cell_x, 240)


func hook_point(near: Vector2) -> Vector2:
	return nearest("HookPoint", near).global_position + HOOK_BODY


func slam() -> void:
	press("slam")
	await step()
	release("slam")


## jumps and slams from where the player stands
func slam_down() -> void:
	await jump()
	await slam()


func play_shrine() -> bool:
	if not await stand_at(9.5):
		return fail("shrine: reach the shrine")
	await slam_down()
	if not await until_landed(30, 3.0, 22.0):
		return fail("shrine: fall through the cracked floor")
	return true


func play_bridge(column_x := 35.0) -> bool:
	if not await stand_at(column_x):
		return fail("bridge: walk to the safe column")
	await slam_down()
	if not await until(func() -> bool: return cell().y > 30.5 and player().is_on_floor(), 120):
		return fail("bridge: break the first layer")
	await slam_down()
	if not await until_landed(42, 34.0, 36.0, 240):
		return fail("bridge: break the second layer")
	return true


func play_plate() -> bool:
	if not await run_to(57.0):
		return fail("plate: run to the pit")
	await jump()
	if not await until(func() -> bool: return cell().x >= 59.0, 60):
		return fail("plate: cross the pit")
	hold(0)
	await slam()
	if not await until(func() -> bool: return nearest("SwitchPlate", Vector2(59.5, 44)).is_on(), 30):
		return fail("plate: the gate opens")
	await until(func() -> bool: return player().is_on_floor(), 60)
	if not await run_and_jump_at(60.2, 1):
		return fail("plate: jump out of the pit")
	return await until_landed(42, 61.0, 77.0, 90)


func play_chasm(slam_x := 89.2) -> bool:
	if not await run_and_jump_at(83.4, 1):
		return fail("chasm: jump off the ledge")
	if not await until(func() -> bool: return cell().x >= slam_x, 90):
		return fail("chasm: fly over the island")
	hold(0)
	await slam()
	if not await until(func() -> bool: return nearest("SwitchPlate", Vector2(89.5, 45)).is_on(), 60):
		return fail("chasm: slam the plate")
	if not await until_landed(46, 88.0, 91.0, 60):
		return fail("chasm: land on the island")
	if not await run_and_jump_at(90.4, 1):
		return fail("chasm: jump off the island")
	return await until_landed(44, 95.0, 105.0, 90)


## jumps in over the spring, slams onto it and steers to land on the shelf the launch reaches
func play_launch(spring_x: float, approach: int, shelf_row: float, landing_x: float, slam_at := -0.15) -> bool:
	if not await run_and_jump_at(spring_x - 2.0 * approach, approach):
		return fail("launch: jump in over the spring")
	if not await until(func() -> bool: return (cell().x - spring_x) * approach >= slam_at, 60):
		return fail("launch: reach the spring")
	hold(0)
	await slam()
	await until(func() -> bool: return player().velocity.y < -300.0, 60)
	if not await steer_to(landing_x, shelf_row, landing_x - 1.5, landing_x + 1.5, 240):
		return fail("launch: land on the shelf")
	return true


func ram_near(x: float) -> Ram:
	return nearest("Ram", Vector2(x, -11)) as Ram


## runs off the ledge and slams beside the sleeping ram, then steps from its back to the far ledge
func play_step(slam_x := 162.3, pit := 0) -> bool:
	var shift := PIT_SPACING * pit
	var ram := ram_near(166.5 + shift)
	hold(1)
	if not await until(func() -> bool: return cell().x >= slam_x + shift, 90):
		return fail("step: run off the ledge")
	hold(0)
	await slam()
	if not await until(func() -> bool: return ram.is_stunned(), 90):
		return fail("step: stun the ram")
	if not await stand_at(163.0 + shift):
		return fail("step: stand by the ram")
	if not await hop_to(166.0 + shift) or not landed_on(-12.5, 165.4 + shift, 167.6 + shift):
		return fail("step: land on the ram's back")
	if not await run_and_jump_at(167.0 + shift, 1):
		return fail("step: jump to the ledge")
	return await until_landed(-16, 171.0 + shift, 176.0 + shift, 90) or fail("step: land on the ledge")


## jumps off the ledge over the last ram and slams onto its back, the bounce carries to the exit ledge
func play_bounce(slam_x := 200.7) -> bool:
	if not await run_and_jump_at(196.0, 1):
		return fail("bounce: jump off the ledge")
	if not await until(func() -> bool: return cell().x >= slam_x, 60):
		return fail("bounce: reach the ram")
	hold(0)
	await slam()
	press("move_up")
	for i in 60:
		if player().velocity.y < -300.0:
			break
		await step()
	if player().velocity.y >= -300.0:
		return fail("bounce: bounce off the ram")
	hold(1)
	return await until_landed(-18, 205.0, 212.0, 120) or fail("bounce: land on the exit ledge")


## runs under the icicles and slams through the cracked floor at the far end
func play_icefall(late := 0) -> bool:
	if not await run_to(236.4, 1, 240):
		return fail("icefall: run the gallery")
	hold(0)
	await wait(late)
	await slam_down()
	if not await until_landed(-8, 214.0, 239.0, 120):
		return fail("icefall: drop through the floor")
	return true


## slams through the floor onto the plate, waits there and then at the door for the echo to hold it open
func play_first_launch(slam_at := -0.15) -> bool:
	return await play_launch(122.5, 1, 24, 131.0, slam_at)


func play_echo(stand := 2.0) -> bool:
	var door := nearest("SwitchBarrier", Vector2(285, -10))
	door_margin = -1
	if not await stand_at(271.5):
		return fail("echo: stand over the cracked floor")
	await slam_down()
	if not await until_landed(-4, 270.0, 273.0, 120):
		return fail("echo: drop onto the plate")
	await wait(ticks(stand))
	if not await run_and_jump_at(272.4, 1) or not await until_landed(-8, 273.0, 284.0, 90):
		return fail("echo: climb out of the recess")
	if not await run_to(283.6, 1, 120):
		return fail("echo: walk to the door")
	hold(0)
	if not await until(func() -> bool: return door._len == 0, 600):
		return fail("echo: the echo never opens the door")
	if not await run_to(286.5, 1, 90):
		return fail("echo: through the door")
	var passed_at := Engine.get_physics_frames()
	if not await run_to(289.0, 1, 60):
		return fail("echo: past the door")
	hold(0)
	if await until(func() -> bool: return door._len > 16, 240):
		door_margin = Engine.get_physics_frames() - passed_at
	return true


func crusher_up(crusher: Crusher) -> bool:
	return crusher.state == Crusher.State.IDLE or (crusher.state == Crusher.State.RETURN and crusher.travel < 40.0)


## breaks the floors down to the given one, the last one `late` ticks after its crusher lifts
func play_floors(last: int, late := 0) -> bool:
	for index in last + 1:
		if not await play_floor(index, late if index == last else 0):
			return false
		if index == 1 and last > 1 and not await walk_on_to(305.5):
			return false
	return true


## the hounds catch up while he waits, he hops over the lunge
func hound_about_to_lunge() -> bool:
	return all_of("Hound").any(func(hound: Hound) -> bool:
		return is_in(hound, &"CROUCH") and hound.global_position.distance_to(player().global_position) < 4.0 * T)


func play_floor(index: int, late := 0) -> bool:
	var floor_row := FLOOR_ROWS[index]
	var slot_x := 310.5 if index % 2 == 0 else 301.5
	var direction := 1 if index % 2 == 0 else -1
	var crusher := nearest("Crusher", Vector2(slot_x, floor_row - 5.0))
	if not await run_to(slot_x - 3.0 * direction, direction, 150):
		return fail("floor %d: run to the slot" % index)
	hold(0)
	var lifted := func() -> bool:
		if player().is_on_floor() and hound_about_to_lunge():
			press("move_up")
		return crusher_up(crusher) and player().is_on_floor()
	if not await until(lifted, 300):
		return fail("floor %d: the crusher never lifts" % index)
	await wait(late)
	if not await run_to(slot_x, direction, 60):
		return fail("floor %d: run into the slot" % index)
	hold(0)
	await slam_down()
	return await until(func() -> bool: return player().global_position.y > crusher.global_position.y + 128.0, 90) or fail("floor %d: fall through the slot" % index)
