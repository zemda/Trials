extends TrialsTest

const ORIGIN := Vector2(0.0, -9000.0)
const WALL_HEIGHT := 700.0

var _wall: StaticBody2D


func test_wall_jump_from_the_wall() -> void:
	await _setup()
	await _slide_down_the_wall()
	var kick := await _press_away()
	check(_is_wall_jump(kick), "pressing away on the wall gave velocity %s" % kick)
	await _teardown()


func test_wall_jump_shortly_after_the_wall_ends() -> void:
	await _setup()
	for late in [0, 2, 4]:
		await _slide_down_the_wall()
		await _fall_past_the_wall_end()
		await physics_frames(late)
		var kick := await _press_away()
		check(_is_wall_jump(kick), "pressing away %d ticks after the wall ended gave velocity %s" % [late, kick])
	await _teardown()


func test_no_wall_jump_long_after_the_wall_ends() -> void:
	await _setup()
	await _slide_down_the_wall()
	await _fall_past_the_wall_end()
	await physics_frames(12)
	var kick := await _press_away()
	check(not _is_wall_jump(kick), "pressing away 12 ticks after the wall ended still jumped (%s)" % kick)
	await _teardown()


func test_pressing_towards_the_wall_in_the_grace_does_nothing() -> void:
	await _setup()
	await _slide_down_the_wall()
	await _fall_past_the_wall_end()
	await between_ticks()
	release("move_right")
	await physics_frames(2)
	var before := player().velocity
	await between_ticks()
	press("move_up")
	press("move_right")
	await physics_frames(2)
	var after := player().velocity
	await release_inputs()
	check(after.y > before.y and after.x >= 0.0,
			"pressing towards the wall in the grace window jumped (%s -> %s)" % [before, after])
	await _teardown()


func test_one_wall_jump_per_wall_touch() -> void:
	await _setup()
	await _slide_down_the_wall()
	var kick := await _press_away()
	check(_is_wall_jump(kick), "pressing away on the wall gave velocity %s" % kick)
	await physics_frames(2)
	await between_ticks()
	press("move_up")
	press("move_left")
	await physics_frames(2)
	var after := player().velocity
	await release_inputs()
	check(after.y > kick.y + 30.0, "a second press in the air jumped again (%s -> %s)" % [kick, after])
	await _teardown()


func _is_wall_jump(velocity: Vector2) -> bool:
	var data: PlayerMovementData = player().movement_data
	return velocity.x < -data.speed / 1.7 * 0.8 and velocity.y < data.jump_velocity * 0.7 * 0.8


func _setup() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	_wall = StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(64.0, WALL_HEIGHT)
	shape.shape = box
	_wall.add_child(shape)
	level.add_child(_wall)
	_wall.global_position = ORIGIN + Vector2(32.0, WALL_HEIGHT / 2.0)
	await physics_frames(3)


func _teardown() -> void:
	await release_inputs()
	_wall.queue_free()
	await physics_frames(2)


func _slide_down_the_wall() -> void:
	await release_inputs()
	player().global_position = ORIGIN + Vector2(-12.0, 400.0)
	player().velocity = Vector2.ZERO
	press("move_right")
	press("move_up")
	await physics_frames(2)
	release("move_up")
	var on_wall_ticks := 0
	for tick in 40:
		await physics_frames(1)
		if player().is_on_wall_only():
			on_wall_ticks += 1
	check(on_wall_ticks >= 20, "the player was on the wall for only %d of 40 ticks" % on_wall_ticks)
	check(player().fsm.current_state.state_name == &"JUMP", "the player is not in the air state")


func _fall_past_the_wall_end() -> void:
	for tick in 200:
		await physics_frames(1)
		if not player().is_on_wall_only():
			return
	check(false, "the player never fell past the end of the wall")


func _press_away() -> Vector2:
	await between_ticks()
	release("move_right")
	press("move_up")
	press("move_left")
	await physics_frames(2)
	var velocity := player().velocity
	await between_ticks()
	release("move_up")
	release("move_left")
	return velocity
