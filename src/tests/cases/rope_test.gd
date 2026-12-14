extends TrialsTest

const ROPE_SCENE := preload("res://nodes/environment/world/rope/Rope.tscn")
const PLAYER_SCENE := preload("res://nodes/player/player.tscn")

const REACH_HEIGHTS_TILES: Array[int] = [0, 2, 4, 6]
const TURN_DEADBAND := 5.0
const TRIAL_TIMEOUT_FRAMES := 1200
const ARENA_ORIGIN := Vector2(-20000.0, -20000.0)

var arena: Node2D
var rope: Rope
var swinger: Player


func build_arena(segment_count: int) -> void:
	free_arena()
	_switch_off_leftover_level()
	arena = Node2D.new()
	arena.name = "RopeArena"
	arena.position = ARENA_ORIGIN
	add_child(arena)
	rope = ROPE_SCENE.instantiate()
	rope.segment_count = segment_count
	arena.add_child(rope)
	await physics_frames(30)


func _switch_off_leftover_level() -> void:
	var scene := get_tree().current_scene
	if scene != null and not scene.is_ancestor_of(self):
		scene.process_mode = Node.PROCESS_MODE_DISABLED


func free_arena() -> void:
	if is_instance_valid(arena):
		arena.queue_free()
	arena = null
	rope = null
	swinger = null


func rope_jump_up_speed() -> float:
	return (load("res://nodes/environment/world/rope/RopeSettings.tres") as RopeSettings).jump_up_speed


func anchor_position() -> Vector2:
	return rope.global_position


func attach_at_bottom() -> void:
	await spawn_player(anchor_position() + Vector2(0.0, rope.max_held_length() + Rope.GRIP_HEIGHT))
	await press_for_one_frame("attach_rope")


func spawn_player(feet: Vector2) -> void:
	swinger = PLAYER_SCENE.instantiate()
	arena.add_child(swinger)
	swinger.global_position = feet
	await physics_frames(2)


func press_for_one_frame(action: StringName) -> void:
	press(action)
	await physics_frames(1)
	release(action)


func is_attached() -> bool:
	return rope.is_held()


func grip_length() -> float:
	return rope.held_length()


func grip_position() -> Vector2:
	return Rope.hands_of(swinger)


func grip_velocity() -> Vector2:
	return swinger.velocity


func is_settled_on_rope() -> bool:
	return rope.is_held()


func hands_angle() -> float:
	var offset := grip_position() - anchor_position()
	return rad_to_deg(atan2(offset.x, offset.y))


func hands_height() -> float:
	return rope.held_length() - (grip_position().y - anchor_position().y)


func pump(against := false) -> int:
	var direction := 1 if grip_velocity().x >= 0.0 else -1
	if against:
		direction = -direction
	_hold_direction(direction)
	return direction


func stop_pumping() -> void:
	_hold_direction(0)


func add_wall(rect: Rect2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	wall.add_child(shape)
	wall.position = arena.to_local(rect.get_center())
	arena.add_child(wall)
	return wall


func player_box(swinger_body: Player) -> Rect2:
	var body := swinger_body.get_node("CollisionShape2D") as CollisionShape2D
	var size := (body.shape as RectangleShape2D).size
	return Rect2(body.global_position - size / 2.0, size)


func run_trial(segment_count: int, dir: int, grip_seg: int, half_swings: int, release_deg: float) -> Dictionary:
	await build_arena(segment_count)
	var result := {"released": false, "reach": {}}
	await attach_at_bottom()
	var frame := 1

	var push := dir if half_swings % 2 == 0 else -dir
	var turns := 0
	var last_sign := 0
	var previous_angle := INF

	var grip_target: float = grip_seg * rope.segment_spacing
	var climb_step: float = rope.settings.climb_speed / 60.0
	while frame < TRIAL_TIMEOUT_FRAMES:
		var at_grip := absf(grip_length() - grip_target) <= climb_step * 0.5 + 0.01
		if is_settled_on_rope() and grip_length() > grip_target + climb_step * 0.5:
			press("climb_rope_up")
		else:
			release("climb_rope_up")

		if is_settled_on_rope():
			var velocity_x := grip_velocity().x
			var motion_sign := 0
			if velocity_x > TURN_DEADBAND:
				motion_sign = 1
			elif velocity_x < -TURN_DEADBAND:
				motion_sign = -1
			if motion_sign != 0:
				if last_sign != 0 and motion_sign != last_sign:
					turns += 1
				last_sign = motion_sign
				push = motion_sign
			_hold_direction(push)

			var offset := grip_position() - anchor_position()
			var angle := rad_to_deg(atan2(offset.x, offset.y)) * dir
			var in_release_swing := turns == half_swings and motion_sign == dir and at_grip
			if in_release_swing and previous_angle != INF and previous_angle < release_deg and angle >= release_deg:
				break
			if turns > half_swings:
				_hold_direction(0)
				release("climb_rope_up")
				free_arena()
				return result
			previous_angle = angle

		await physics_frames(1)
		frame += 1

	if frame >= TRIAL_TIMEOUT_FRAMES:
		_hold_direction(0)
		release("climb_rope_up")
		free_arena()
		return result

	release("climb_rope_up")
	result.released = true
	result.release_frame = frame
	result.release_position = swinger.global_position - anchor_position()
	press("jump_off_rope")
	_hold_direction(dir)
	await physics_frames(1)
	release("jump_off_rope")

	await _track_flight(result, dir)
	_hold_direction(0)
	free_arena()
	return result


func _track_flight(result: Dictionary, dir: int) -> void:
	var anchor := anchor_position()
	var lowest_line: float = anchor.y + REACH_HEIGHTS_TILES.max() * TILE_SIZE
	var release_y: float = result.release_position.y + anchor.y
	var apex_y := release_y
	var previous := swinger.global_position
	var path := PackedVector2Array([previous - anchor])
	for i in 600:
		await physics_frames(1)
		var current := swinger.global_position
		path.append(current - anchor)
		apex_y = minf(apex_y, current.y)
		for tiles in REACH_HEIGHTS_TILES:
			var line := anchor.y + tiles * TILE_SIZE
			if previous.y < line and current.y >= line:
				var t := (line - previous.y) / (current.y - previous.y)
				var x := lerpf(previous.x, current.x, t)
				result.reach[tiles] = (x - anchor.x) * dir
		previous = current
		if current.y > lowest_line + TILE_SIZE:
			break
	result.apex_height = release_y - apex_y
	result.path = path


func _hold_direction(direction: int) -> void:
	if direction > 0:
		release("move_left")
		press("move_right")
	elif direction < 0:
		release("move_right")
		press("move_left")
	else:
		release("move_left")
		release("move_right")
