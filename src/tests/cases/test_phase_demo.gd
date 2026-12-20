extends PhaseTest

const DEMO := "res://tests/fixtures/phase_demo.tscn"
const BEAT := "res://tests/fixtures/phase_beat_demo.tscn"
const T := 16.0

var demo: Node
var ctl: PhaseController


func _begin(path: String) -> void:
	demo = await load_level(path)
	ctl = null
	for node in get_tree().get_nodes_in_group("phase_controller"):
		if not node.is_queued_for_deletion():
			ctl = node


func _cell() -> Vector2:
	var p := player().global_position
	return Vector2(snappedf(p.x / T, 0.1), snappedf(p.y / T, 0.1))


func _hop(dir: StringName, hold: int, total: int) -> void:
	await release_inputs()
	await between_ticks()
	press(dir)
	press("move_up")
	await physics_frames(hold)
	release("move_up")
	await physics_frames(total - hold)


func _walk(dir: StringName, ticks: int) -> void:
	await release_inputs()
	press(dir)
	await physics_frames(ticks)
	release(dir)


func _leap_to(tx: float, top: float, hold: int = 16) -> bool:
	await release_inputs()
	await between_ticks()
	press("move_up")
	for tick in 140:
		if tick == hold:
			release("move_up")
		var dx := tx * T - player().global_position.x
		release("move_left")
		release("move_right")
		if absf(dx) > 3.0 + absf(player().velocity.x) * 0.25 or dx * player().velocity.x < 0.0:
			press("move_right" if dx > 0 else "move_left")
		await physics_frames(1)
		if tick > hold and player().is_on_floor() and absf(player().global_position.y - (top * T - 3.0)) < 4.0 and absf(dx) < 10.0:
			await release_inputs()
			await physics_frames(30)
			return true
	await release_inputs()
	return false


func _climb(ticks: int) -> bool:
	await release_inputs()
	await between_ticks()
	press("move_up")
	for tick in ticks:
		release("move_left")
		release("move_right")
		var heading := -1.0 if ctl.group == 0 else 1.0
		if not player().is_on_floor() and player().is_on_wall_only():
			heading = -heading
		if _cell().y < -13.5:
			heading = 1.0
		press("move_right" if heading > 0.0 else "move_left")
		await physics_frames(1)
		if player().is_on_floor() and _cell().y < -13.5 and _cell().x > 55.5:
			await release_inputs()
			return true
	await release_inputs()
	return false


func test_room_one_stairs() -> void:
	await _begin(DEMO)
	var swaps := [0]
	ctl.swapped.connect(func(_group: int) -> void: swaps[0] += 1)
	await _walk(&"move_right", 8)
	var steps := [[7.0, 2.0], [14.0, 0.0], [21.0, -2.0], [28.0, 0.0], [35.0, 2.0], [44.0, 4.0]]
	for step in steps:
		var before: int = swaps[0]
		var ok := await _leap_to(step[0], step[1])
		check(ok, "could not reach the step at cell %s" % step[0])
		check(swaps[0] == before + 1, "the leap to cell %s swapped %d times" % [step[0], swaps[0] - before])
	check(player().global_position.x > 42.0 * T, "the staircase did not end at the checkpoint")


func test_room_one_first_step_waits_for_the_jump() -> void:
	await _begin(DEMO)
	var first: PhaseBlock = null
	for block in get_tree().get_nodes_in_group("phase_blocks"):
		if block.global_position.x < 10.0 * T and block.group == 1:
			first = block
	check(first != null and not first.is_solid(), "the first step is solid before the first jump")
	await _walk(&"move_right", 8)
	await _leap_to(7.0, 2.0)
	check(first.is_solid(), "the first step did not turn solid on the jump")


func test_room_two_shaft() -> void:
	await _begin(DEMO)
	player().global_position = Vector2(45.0, 3.8) * T
	await physics_frames(10)
	ctl.set_state(1)
	await _walk(&"move_right", 70)
	check(_cell().x > 53.0 and _cell().x < 55.0, "the player is not in the shaft at %s" % _cell())
	var swaps := [0]
	ctl.swapped.connect(func(_group: int) -> void: swaps[0] += 1)
	var top := await _climb(400)
	check(top, "the wall jumps did not carry the player out of the shaft, ended at %s" % _cell())
	check(swaps[0] >= 4, "only %d swaps while climbing" % swaps[0])


func test_room_three_spring_keeps_the_state() -> void:
	await _begin(DEMO)
	player().global_position = Vector2(61.0, -14.2) * T
	await physics_frames(20)
	ctl.set_state(0)
	await _walk(&"move_right", 60)
	check(_cell().x < 64.0, "the solid gate did not stop the player at %s" % _cell())
	await _hop(&"move_left", 7, 40)
	check(ctl.group == 1, "the hop did not swap the gate away")
	await release_inputs()
	press("move_right")
	var launched := false
	var swaps_after := 0
	ctl.swapped.connect(func(_group: int) -> void: swaps_after += 1)
	for tick in 260:
		await physics_frames(1)
		if player().velocity.y < -500.0:
			launched = true
		if launched and tick > 70 and player().is_on_floor():
			break
	await release_inputs()
	check(launched, "the spring never launched the player")
	check(swaps_after == 0, "the spring launch swapped %d times" % swaps_after)
	check(player().is_on_floor() and _cell().y < -19.0, "the player did not land on the ledge, at %s" % _cell())


func test_room_four_beat_crossing() -> void:
	await _begin(BEAT)
	check(ctl.mode == PhaseController.Mode.BEAT, "the beat room is not in beat mode")
	for tick in 120:
		if player().global_position.x >= 9.5 * T:
			break
		press("move_right")
		await physics_frames(1)
	await release_inputs()
	for tick in 400:
		if ctl.group == 0 and ctl.ticks_to_swap() >= 80:
			break
		await physics_frames(1)
	check(await _leap_to(13.5, 8.0), "did not land on the first platform at %s" % _cell())
	var centers := [19.5, 25.5, 31.5, 37.5, 43.5]
	for tx: float in centers:
		for tick in 120:
			if ctl.ticks_to_swap() <= 10:
				break
			await physics_frames(1)
		var landed := await _leap_to(tx, 8.0)
		check(landed, "did not land on the platform at %.1f, player at %s" % [tx, _cell()])
		if not landed:
			return
	for tick in 120:
		if ctl.ticks_to_swap() > 40:
			break
		await physics_frames(1)
	check(await _leap_to(51.5, 8.0), "did not reach the final floor at %s" % _cell())


func test_room_four_beat_restarts_after_death() -> void:
	await _begin(BEAT)
	await physics_frames(130)
	check(ctl.group == 1, "the beat did not swap the groups")
	player().die()
	await physics_frames(ceili(get_tree().current_scene.respawn_delay * Engine.physics_ticks_per_second) + 5)
	check(ctl.group == 0, "the group was not restored after death")
	check(ctl.ticks_to_swap() >= 85, "the beat did not restart after death, %d ticks left" % ctl.ticks_to_swap())
