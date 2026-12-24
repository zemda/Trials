class_name RoutePlayer
extends TrialsTest
## What a player has on a route: the keys, the mouse and their eyes. Moves never write to the world.

const T := 16.0
const FEET := 3.0
var shot_tolerance_deg := 1.0

var level: LevelManager
var deaths := 0
var failure := ""
var tracing := false
var _mouse_at := Vector2.ZERO
var _mouse_down := false


func cell() -> Vector2:
	return cells_of(player().global_position) + Vector2(0.0, FEET / T)


## between the world and the cells a route is written in
func cells_of(world: Vector2) -> Vector2:
	return world / T


func world_of(at: Vector2) -> Vector2:
	return at * T


func where() -> String:
	return "(%.1f, %.1f)" % [cell().x, cell().y]


func ticks(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


## false, remembering why, so a leg can say where it went wrong
func fail(reason: String) -> bool:
	failure = "%s at %s" % [reason, where()]
	return false


func nearest(type: String, near: Vector2) -> Node2D:
	var best: Node2D = null
	var spot := world_of(near)
	for node: Node2D in all_of(type):
		if best == null or node.global_position.distance_to(spot) < best.global_position.distance_to(spot):
			best = node
	return best


func all_of(type: String) -> Array[Node]:
	return level.find_children("*", type, true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())


## a death ends what the player was doing, and so does the exit, which takes the level away
func interrupted() -> bool:
	return deaths > 0 or not is_instance_valid(level) or level.is_completed()


func step() -> void:
	await get_tree().physics_frame
	if tracing and Engine.get_physics_frames() % 4 == 0:
		print("TRACE f%d %s v%s %s" % [Engine.get_physics_frames(), where(), player().velocity.round(), player().fsm.current_state.state_name])


## steps until `done` holds, false on a death, a finished level or a timeout
func until(done: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		if done.call():
			return true
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return deaths == 0 and is_instance_valid(level) and done.call()
	return done.call()


func wait(frames: int) -> void:
	for i in frames:
		await step()


func hold(direction: int) -> void:
	if direction > 0:
		release("move_left")
		press("move_right")
	elif direction < 0:
		release("move_right")
		press("move_left")
	else:
		release("move_left")
		release("move_right")


func stop(frames := 1) -> void:
	hold(0)
	await wait(frames)


func jump() -> void:
	press("move_up")
	for i in 6:
		await step()
		if player().velocity.y < 0.0:
			break


func release_jump_after_the_peak() -> void:
	if player().velocity.y > 0.0:
		release("move_up")


## direction 0 heads for cell_x, otherwise runs that way until past it
func run_to(cell_x: float, direction := 0, max_frames := 600) -> bool:
	if direction == 0:
		direction = 1 if cell_x > cell().x else -1
	hold(direction)
	return await until(func() -> bool: return (cell().x - cell_x) * direction >= 0.0, max_frames)


func run_and_jump_at(cell_x: float, direction := 0, max_frames := 600) -> bool:
	if not await run_to(cell_x, direction, max_frames):
		return false
	await jump()
	return deaths == 0


func landed_on(row: float, min_x := -INF, max_x := INF) -> bool:
	return player().is_on_floor() and absf(cell().y - row) < 0.25 and cell().x >= min_x and cell().x <= max_x \
			and not player()._is_in_knockback


func until_landed(row: float, min_x := -INF, max_x := INF, max_frames := 400) -> bool:
	return await until(func() -> bool: return landed_on(row, min_x, max_x), max_frames)


## runs to cell_x and stops there with no speed left
func stand_at(cell_x: float, max_frames := 600) -> bool:
	for attempt in 6:
		if absf(cell().x - cell_x) < 0.15 and player().is_on_floor() and absf(player().velocity.x) < 1.0:
			return true
		var direction := 1 if cell_x > cell().x else -1
		var friction := player().movement_data.friction
		var arrived := func() -> bool:
			var vx := player().velocity.x
			var brake := vx * absf(vx) / (2.0 * friction) / T
			return (cell().x + brake - cell_x) * direction >= -0.05
		hold(direction)
		if not await until(arrived, max_frames):
			return false
		await stop()
		await until(func() -> bool: return player().is_on_floor() and absf(player().velocity.x) < 1.0, 60)
	return absf(cell().x - cell_x) < 0.3


## one tick of air control toward target_x, braking in time
func steer(target_x: float, slack := 2.0) -> void:
	var dx := (target_x - cell().x) * T
	var vx := player().velocity.x
	var braking := vx * absf(vx) / (2.0 * player().movement_data.air_acceleration)
	hold(1 if dx - braking > slack else (-1 if dx - braking < -slack else 0))


## jumps and steers toward target_x until standing again
func hop_to(target_x: float, max_frames := 120) -> bool:
	await jump()
	for i in max_frames:
		steer(target_x)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			hold(0)
			return true
	return false


## steers a player already in the air toward target_x and checks where they come down
func steer_to(target_x: float, row: float, min_x: float, max_x: float, max_frames := 150) -> bool:
	for i in max_frames:
		steer(target_x)
		await step()
		if interrupted():
			break
		if i > 3 and player().is_on_floor():
			break
	hold(0)
	return landed_on(row, min_x, max_x)


## attach reacts to a fresh press, so it is tapped every other tick near the rope
func grab(rope: Rope, max_frames := 120) -> bool:
	for i in max_frames:
		if i % 2 == 0:
			press("attach_rope")
		else:
			release("attach_rope")
		await step()
		release_jump_after_the_peak()
		if rope.is_held():
			release("attach_rope")
			release("move_up")
			return true
		if interrupted() or (i > 5 and player().is_on_floor()):
			break
	release("attach_rope")
	return false


func climb(rope: Rope, held: float, max_frames := 240) -> bool:
	hold(0)
	var way := "climb_rope_up" if rope.held_length() > held else "climb_rope_down"
	press(way)
	var done := await until(func() -> bool: return absf(rope.held_length() - held) < 3.0 or not rope.is_held(), max_frames)
	release(way)
	return done and rope.is_held()


func jump_off_rope(direction: int) -> void:
	press("jump_off_rope")
	hold(direction)
	await step()
	release("jump_off_rope")


func grappling_hook() -> Node2D:
	return player().get_node("GrapplingHook")


func screen_rect() -> Rect2:
	var viewport := get_viewport()
	return viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()


func point_mouse_at(world: Vector2) -> void:
	var viewport := get_viewport()
	var camera: PlayerCamera = player().camera
	_mouse_at = viewport.get_screen_transform() * (viewport.get_mouse_position() + (world - camera.mouse_world()) * camera.zoom)
	var motion := InputEventMouseMotion.new()
	motion.position = _mouse_at
	motion.global_position = _mouse_at
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


## points at `target` and clicks, keeping the button down; false when it is off the screen or the shot flew elsewhere
func shoot(target: Vector2) -> bool:
	if not screen_rect().has_point(target):
		return fail("aimed off the screen at %s" % (target / T).snapped(Vector2(0.1, 0.1)))
	if _mouse_down:
		await let_go()
	await between_ticks()
	await get_tree().physics_frame
	point_mouse_at(target)
	_click(true)
	await get_tree().process_frame
	var anchors := get_tree().get_nodes_in_group("grapple_anchor")
	if anchors.is_empty():
		return fail("the hook did not fire")
	var anchor: Node2D = anchors.back()
	var along: Vector2 = target - anchor.global_position
	var off := rad_to_deg(asin(clampf(absf(anchor.get_direction().cross(along)) / maxf(along.length(), 1.0), 0.0, 1.0)))
	if off > shot_tolerance_deg:
		return fail("the shot flew %.1f degrees off %s" % [off, (target / T).snapped(Vector2(0.1, 0.1))])
	return true


func hooked_within(max_frames: int) -> bool:
	for i in max_frames:
		if grappling_hook().is_hooked():
			return true
		await step()
		if interrupted():
			return false
	return grappling_hook().is_hooked()


func let_go() -> void:
	_click(false)
	await step()


func release_inputs() -> void:
	if _mouse_down:
		_click(false)
	await super()


func _click(down: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = down
	button.position = _mouse_at
	button.global_position = _mouse_at
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	_mouse_down = down
