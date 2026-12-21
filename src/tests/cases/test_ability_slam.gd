extends AbilityTest

const CRACKED_FLOOR := Vector2(1704.0, -32.0)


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
