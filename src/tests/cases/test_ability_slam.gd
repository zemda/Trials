extends AbilityTest

const SPIKES := "res://nodes/environment/traps/spikes.tscn"
const CRACKED_FLOOR := Vector2(1704.0, -32.0)
const PLATE := Vector2(1816.0, -32.0)
const SPRING_X := 1992.0
const EXIT_TOP := -160.0
const RAM_FEET := Vector2(2232.0, -32.0)


func _slam() -> void:
	await tap(AbilityInputs.SLAM)
	var landed := await ticks_until(func() -> bool: return state() == &"SLAM_LAND", 90)
	check(landed > 0, "the slam lands")
	await physics_frames(2)


func _demo(flags: int) -> void:
	level = await load_level(DEMO)
	player().abilities.set_all(flags)


func _cracked_left() -> int:
	return level.get_node("Blocks").get_children().filter(func(node: Node) -> bool: return node is CrackedBlock).size()


func test_a_slam_hangs_then_dives_straight_down() -> void:
	await arena(SLAM)
	var data := player().movement_data
	press("move_right")
	await jump_to_apex()
	await tap(AbilityInputs.SLAM)
	await get_tree().physics_frame
	check(state() == &"SLAM_WINDUP", "the slam starts with a windup (state %s)" % state())
	var hang := player().global_position
	var windup := roundi(data.slam_windup * Engine.physics_ticks_per_second)
	var dove := await ticks_until(func() -> bool: return state() == &"SLAM", windup + 2)
	check(dove > 0, "the dive follows the windup")
	check(player().global_position.distance_to(hang) < 0.01, "the windup hangs in place")
	check_near(player().velocity.y, data.slam_speed, 0.01, "the dive falls at slam_speed")
	check_near(player().velocity.x, 0.0, 0.01, "the dive is straight down with a direction held")
	var landed := await ticks_until(func() -> bool: return state() == &"SLAM_LAND", 60)
	check(landed > 0, "the dive lands")
	var recovered := await ticks_until(func() -> bool: return state() == &"RUN", 30)
	check(recovered > 0, "the player runs on after the landing lag")
	await clear()


func test_only_a_slam_breaks_the_cracked_floor() -> void:
	await _demo(DASH | SLAM)
	await place(CRACKED_FLOOR)
	await jump_to_apex()
	await ticks_until(func() -> bool: return player().is_on_floor(), 90)
	await physics_frames(5)
	check(_cracked_left() == 3, "a plain landing leaves the cracked floor")
	await jump_to_apex()
	await _slam()
	check(_cracked_left() == 0, "the slam breaks all three cracked blocks (%d left)" % _cracked_left())
	var fell := await ticks_until(func() -> bool: return player().global_position.y > 0.0, 60)
	check(fell > 0, "the player drops into the pocket under the floor")
	await clear()


func test_a_heavy_plate_needs_a_slam_and_opens_the_gate() -> void:
	await _demo(DASH | SLAM)
	var plate: SwitchPlate = level.get_node("Switches/SwitchPlate")
	var gate: SwitchBarrier = level.get_node("Switches/SwitchGate")
	await place(PLATE, 20)
	check(not plate.is_on(), "standing on a heavy plate does nothing")
	await jump_to_apex()
	await ticks_until(func() -> bool: return player().is_on_floor(), 90)
	await physics_frames(5)
	check(not plate.is_on(), "landing on it from a jump does nothing")
	await jump_to_apex()
	await _slam()
	check(plate.is_on(), "a slam presses it")
	var opened := await ticks_until(gate.is_open, 180)
	check(opened > 0, "the gate on its channel opens")
	press("move_left")
	await physics_frames(40)
	check(plate.is_on() and gate.is_open(), "the latched plate stays down after the player walks off")
	await clear()


func _spring_apex(slam: bool) -> float:
	await place(Vector2(SPRING_X, -120.0), 1)
	if slam:
		await tap(AbilityInputs.SLAM)
	var launched := await ticks_until(func() -> bool: return player().velocity.y < -100.0, 120)
	check(launched > 0, "the spring launches the player")
	var apex := player().global_position.y
	for tick in 90:
		await get_tree().physics_frame
		apex = minf(apex, player().global_position.y)
	return apex


func test_a_slam_onto_a_spring_launches_much_higher() -> void:
	await _demo(DASH | SLAM)
	var fall_apex := await _spring_apex(false)
	var slam_apex := await _spring_apex(true)
	metric("spring_apex_fall", fall_apex)
	metric("spring_apex_slam", slam_apex)
	check(fall_apex > EXIT_TOP, "a plain fall on the spring stays below the exit ledge (apex %.0f)" % fall_apex)
	check(slam_apex < EXIT_TOP - 16.0, "a slam on the spring clears the exit ledge (apex %.0f)" % slam_apex)
	await clear()


func test_a_slam_bounces_off_a_ram_and_stuns_it() -> void:
	await _demo(DASH | SLAM)
	var ram: Ram = level.get_node("Enemies/Ram")
	await place(RAM_FEET + Vector2(0.0, -110.0), 1)
	await tap(AbilityInputs.SLAM)
	var bounced := await ticks_until(func() -> bool: return player().velocity.y < 0.0, 60)
	check(bounced > 0, "the slam bounces off the ram")
	check_near(player().velocity.y, -player().movement_data.slam_bounce_speed, 30.0, "the bounce is slam_bounce_speed")
	check(ram.is_stunned(), "the ram is stunned (state %s)" % ram.state_name())
	check(ram.hits == 0 and not player().is_dead, "the ram did not hit the player")
	await clear()


func test_the_shockwave_stuns_a_ram_beside_the_landing() -> void:
	await _demo(DASH | SLAM)
	var ram: Ram = level.get_node("Enemies/Ram")
	await place(RAM_FEET + Vector2(-32.0, -60.0), 1)
	await _slam()
	check(ram.is_stunned(), "a ram within the shockwave is stunned (state %s)" % ram.state_name())
	check(ram.hits == 0 and not player().is_dead, "the ram did not hit the player")
	await clear()


func test_spikes_still_kill_a_slam() -> void:
	await arena(SLAM)
	add(load(SPIKES).instantiate(), ORIGIN + Vector2(-8.0, 0.0))
	await place(ORIGIN + Vector2(0.0, -150.0))
	await tap(AbilityInputs.SLAM)
	var died := await ticks_until(func() -> bool: return player().is_dead, 60)
	check(died > 0, "slamming onto spikes kills")
	await clear()
