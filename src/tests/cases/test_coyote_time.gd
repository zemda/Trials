extends TrialsTest

const ORIGIN := Vector2(0.0, -7000.0)
const LEDGE_LENGTH := 300.0


func _ledge(level: Node) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(LEDGE_LENGTH, 32.0)
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = ORIGIN + Vector2(LEDGE_LENGTH * 0.5 - 100.0, 16.0)
	return body


## Runs off the ledge, presses jump `ticks_late` ticks after leaving it and
## returns the highest upward speed seen afterwards.
func _jump_after_leaving(ticks_late: int) -> float:
	player().global_position = ORIGIN
	player().velocity = Vector2.ZERO
	await physics_frames(10)
	press("move_right")
	for tick in 200:
		await get_tree().physics_frame
		if not player().is_on_floor():
			break
	await physics_frames(ticks_late)
	press("move_up")
	var fastest_up := 0.0
	for tick in 6:
		await get_tree().physics_frame
		fastest_up = maxf(fastest_up, -player().velocity.y)
	await release_inputs()
	return fastest_up


func test_jump_works_shortly_after_walking_off_an_edge() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var ledge := _ledge(level)
	await physics_frames(3)
	var jump_speed: float = -player().movement_data.jump_velocity

	var in_time := await _jump_after_leaving(2)
	check(in_time > jump_speed * 0.9, "a jump 2 ticks after the edge is a full jump (up speed %.0f)" % in_time)
	var too_late := await _jump_after_leaving(12)
	check(too_late <= 0.0, "a jump 12 ticks after the edge does nothing (up speed %.0f)" % too_late)

	var window: float = player().movement_data.coyote_time
	player().movement_data.coyote_time = 0.0
	var switched_off := await _jump_after_leaving(2)
	player().movement_data.coyote_time = window
	check(switched_off <= 0.0, "coyote_time 0 turns it off (up speed %.0f)" % switched_off)

	ledge.queue_free()
	await physics_frames(2)


func test_a_held_jump_is_not_repeated_in_the_air() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var ledge := _ledge(level)
	await physics_frames(3)
	player().global_position = ORIGIN
	player().velocity = Vector2.ZERO
	await physics_frames(10)
	press("move_up")
	var jumps := 0
	var last_speed := 0.0
	for tick in 30:
		await get_tree().physics_frame
		if player().velocity.y < last_speed - 100.0:
			jumps += 1
		last_speed = player().velocity.y
	await release_inputs()
	check(jumps == 1, "holding jump gives one jump before landing (got %d)" % jumps)
	ledge.queue_free()
	await physics_frames(2)
