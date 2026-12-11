extends TrialsTest
## Shared helpers of the rope tests: an empty arena (no floor, no tiles) with a
## rope hung from a fixed anchor and a real player scene next to it, plus a
## scripted swing-and-release strategy used to measure how far the rope throws
## the player.
##
## The player is driven only through input actions, exactly as in the game.

const ROPE_SCENE := preload("res://nodes/environment/world/rope/Rope.tscn")
const PLAYER_SCENE := preload("res://nodes/player/player.tscn")

## Heights at which the reach is measured, in tiles below the rope anchor.
const REACH_HEIGHTS_TILES: Array[int] = [0, 2, 4, 6]
## Turnarounds slower than this (px/s) are not counted as a change of direction.
const TURN_DEADBAND := 5.0
## A trial that has not released after this long is abandoned.
const TRIAL_TIMEOUT_FRAMES := 1200
## Where the arena is built: far from the geometry of any level an earlier test
## may have left loaded.
const ARENA_ORIGIN := Vector2(-20000.0, -20000.0)

var arena: Node2D
var rope: Rope
var swinger: Player


## Builds a fresh arena with the rope anchor at its origin and waits for the rope to settle.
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


## A level loaded by an earlier test stays the current scene: its player would
## react to this test's input and its bodies would share the physics space.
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


func anchor_position() -> Vector2:
	return rope.global_position


## Spawns the player with its hands at the lowest point it can hold, at rest,
## and presses attach for one frame.
func attach_at_bottom() -> void:
	await spawn_player(anchor_position() + Vector2(0.0, rope.max_held_length() + Rope.GRIP_HEIGHT))
	await press_for_one_frame("attach_rope")


## Puts a fresh player scene into the arena with its feet at the given point.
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


## Rope length between the anchor and the hands, px.
func grip_length() -> float:
	return rope.held_length()


func grip_position() -> Vector2:
	return Rope.hands_of(swinger)


func grip_velocity() -> Vector2:
	return swinger.velocity


func is_settled_on_rope() -> bool:
	return rope.is_held()


## Angle of the hands from straight below the anchor, degrees, positive to the right.
func hands_angle() -> float:
	var offset := grip_position() - anchor_position()
	return rad_to_deg(atan2(offset.x, offset.y))


## Height of the hands above the lowest point of the swing circle, px.
func hands_height() -> float:
	return rope.held_length() - (grip_position().y - anchor_position().y)


## Holds left or right along the current swing direction (pumping in rhythm),
## or against it when against is true. Returns the direction held.
func pump(against := false) -> int:
	var direction := 1 if grip_velocity().x >= 0.0 else -1
	if against:
		direction = -direction
	_hold_direction(direction)
	return direction


func stop_pumping() -> void:
	_hold_direction(0)


## Adds a solid block (collision layer 1, like the level tiles) to the arena.
func add_wall(rect: Rect2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	wall.add_child(shape)
	# Placed before it enters the tree, so the physics server never sees it at
	# the origin (where it would shove the player out sideways).
	wall.position = arena.to_local(rect.get_center())
	arena.add_child(wall)
	return wall


## The player's collision box in global coordinates.
func player_box(player: Player) -> Rect2:
	var body := player.get_node("CollisionShape2D") as CollisionShape2D
	var size := (body.shape as RectangleShape2D).size
	return Rect2(body.global_position - size / 2.0, size)


# --- Scripted strategy ---

## Pushes along the swing (left/right) to pump, waits for the given number of
## turnarounds, and releases (jump_off_rope) when the angle of the grip from
## the vertical crosses release_deg while moving in dir (+1 right, -1 left).
## The player first climbs to the top of link grip_seg (grip_seg * spacing
## from the anchor) and keeps holding the direction of
## travel in the air after the release, which maximises the horizontal reach.
##
## Returns a dictionary: released (bool), release_frame (frames since the
## attach press), release_position, apex_height (px above the release point)
## reach (tiles below anchor -> horizontal distance from the anchor in dir
## at which the player's feet cross that height going down, absent if never)
## and path (the feet relative to the anchor on every frame after the release).
func run_trial(segment_count: int, dir: int, grip_seg: int, half_swings: int, release_deg: float) -> Dictionary:
	await build_arena(segment_count)
	var result := {"released": false, "reach": {}}
	await attach_at_bottom()
	var frame := 1

	# The first push goes the way that makes the release swing travel in dir.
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
