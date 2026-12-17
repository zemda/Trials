extends "res://tests/hook_toy_test.gd"
## Each room of the hook crate demo played with the hook and the movement keys.

const DEMO := "res://tests/fixtures/hook_crate_demo.tscn"
const T := 16.0
const FLOOR := 14 * T
const FEET := 3.0

var deaths := 0


func _count_death() -> void:
	deaths += 1


func _demo() -> void:
	await use_level(DEMO)
	deaths = 0
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	await physics_frames(20)


func _crates() -> Array[HookCrate]:
	var found: Array[HookCrate] = []
	for node in level.get_node("Crates").get_children():
		found.append(node)
	found.sort_custom(func(a: HookCrate, b: HookCrate) -> bool: return a.home.x < b.home.x)
	return found


func _wait_for(done: Callable, seconds: float) -> int:
	for tick in roundi(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if done.call():
			return tick
	return -1


func _walk_to(x: float) -> void:
	var action := &"move_right" if x > player().global_position.x else &"move_left"
	var right := action == &"move_right"
	await between_ticks()
	press(action)
	var blocked := func() -> bool: return player().is_on_wall() and player().get_wall_normal().x * (1.0 if right else -1.0) < 0.0
	await _wait_for(func() -> bool: return (player().global_position.x >= x) == right or blocked.call(), 6.0)
	release(action)
	await _wait_for(func() -> bool: return player().is_on_floor() and absf(player().velocity.x) < 1.0, 1.0)


## Jumps holding `direction`, lets go of it after `steer` ticks or on landing.
func _jump_toward(direction: StringName, hold: int, steer: int) -> void:
	await between_ticks()
	press(direction)
	press(&"move_up")
	var left_floor := false
	for tick in 150:
		await get_tree().physics_frame
		if tick == hold:
			release(&"move_up")
		if tick == hold + steer:
			release(direction)
		left_floor = left_floor or not player().is_on_floor()
		if left_floor and player().is_on_floor():
			break
	release(&"move_up")
	release(direction)
	await physics_frames(2)


func _teleport(x: float, floor_y: float) -> void:
	await reset_player(Vector2(x, floor_y - FEET), 10)


func _feet() -> float:
	return player().global_position.y + FEET


func _on_floor_at(feet_y: float) -> bool:
	return player().is_on_floor() and absf(_feet() - feet_y) < 1.5


func _reel_in(crate: HookCrate, aim: Vector2) -> bool:
	shoot_at(aim)
	if not check(await hooked_tick(60) >= 0, "the shot missed the crate"):
		return false
	check(hook.is_pulling(), "a shot from the ground does not reel the crate in")
	var resting := func() -> bool:
		return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.distance_to(crate.home) > 40.0
	var done := await _wait_for(resting, 5.0) >= 0
	release(&"grapple")
	await physics_frames(5)
	return done


func _walk_into_the_exit() -> bool:
	await between_ticks()
	press(&"move_right")
	var done := await _wait_for(func() -> bool: return level._is_completed, 4.0) >= 0
	await release_inputs()
	return done


func _report(room: String) -> String:
	return "%s: player at (%.1f, %.1f) floor %s deaths %d" % [room, player().global_position.x, _feet(), player().is_on_floor(), deaths]


func test_room_a_the_crate_is_a_step() -> void:
	await _demo()
	var crate := _crates()[0]
	await _walk_to(24 * T)
	check(player().global_position.x > 23 * T and _on_floor_at(FLOOR), _report("at the foot of the wall"))
	await _jump_toward(&"move_right", 30, 30)
	check(_on_floor_at(FLOOR), _report("the wall is too high to jump"))
	check(await _reel_in(crate, crate.global_position), "the crate did not come to rest by the wall")
	var gap := player().global_position.x - HookCrate.PLAYER_HALF - (crate.global_position.x + HookCrate.HALF)
	metric("crate_gap_to_player_px", snappedf(gap, 0.1))
	await _jump_toward(&"move_left", 10, 6)
	check(_on_floor_at(FLOOR - 2 * T), _report("on top of the crate"))
	await _jump_toward(&"move_right", 30, 40)
	check(_on_floor_at(8 * T), _report("on top of the wall"))
	await _walk_to(37 * T)
	check(_on_floor_at(FLOOR), _report("at the checkpoint of room B"))
	check(deaths == 0, "no deaths (%d)" % deaths)


func test_room_b_the_crate_holds_the_plate_down() -> void:
	await _demo()
	var crate := _crates()[1]
	var plate: SwitchPlate = level.get_node("Switches").get_children().filter(func(n: Node) -> bool: return n is SwitchPlate)[0]
	var gate: SwitchBarrier = level.get_node("Switches").get_children().filter(func(n: Node) -> bool: return n is SwitchBarrier)[0]
	await _teleport(36 * T + 8.0, FLOOR)
	await _walk_to(plate.global_position.x)
	check(await _wait_for(func() -> bool: return gate._len == 0, 1.5) >= 0, "standing on the plate opens the gate")
	await _walk_to(70 * T)
	check(player().global_position.x < gate.global_position.x, _report("the gate shut before the player got there from the plate"))
	await _walk_to(plate.global_position.x + HookCrate.HALF + HookCrate.PLAYER_HALF + crate.stop_gap)
	check(await _reel_in(crate, crate.global_position + Vector2(HookCrate.HALF, -12.0)), "the crate did not come to rest beside the player")
	metric("crate_x_over_plate", snappedf(crate.global_position.x - plate.global_position.x, 0.1))
	check(plate.is_on(), "the crate does not hold the plate down (crate at %.1f, plate at %.1f)" % [crate.global_position.x, plate.global_position.x])
	check(await _wait_for(func() -> bool: return gate._len == 0, 1.5) >= 0, "the gate did not open for the crate")
	await _walk_to(64 * T)
	check(player().global_position.x > gate.global_position.x + T and _on_floor_at(FLOOR), _report("through the gate"))
	check(deaths == 0, "no deaths (%d)" % deaths)
	check(await _walk_into_the_exit(), _report("walked into the exit and finished the level"))
