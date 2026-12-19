extends Node
## Plays one scripted take of the demo level and quits, so a movie run is repeatable.

const LEVEL := "res://tests/fixtures/rig_demo.tscn"
const Takes := preload("res://tests/tools/rig/takes.gd")
const CURSOR := preload("res://assets/cursor/4.png")
const SETTLE_FRAMES := 30
const SHOT_WORLD := Vector2(56, 64)
const SHOT_CENTRE := Vector2(0, -14)
const SHOT_ZOOM := 4
const AIM_FOLLOW := 0.12
const CAMERA_LIFT := Vector2(0.0, -18.0)

var options := {}

var _take: Dictionary
var _events: Array = []
var _next_event := 0
var _start_tick := -1
var _level: Node
var _camera: Camera2D
var _cursor: Sprite2D
var _aim := Vector2.ZERO
var _aim_target := Vector2.ZERO
var _stamp: Label
var _shots := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().always_on_top = false
	seed(7)
	GameOptions.set_screen_shake_enabled(false)
	GameOptions.set_ghost_enabled(false)
	GameOptions.set_rig_enabled(options.get("rig", "off") == "on")
	_take = Takes.ALL[options.get("take", "ground")]
	_events = _take.events
	GameManager.start_session(RunSession.new(RunSession.Mode.FULL_RUN, LevelCatalog.route_from(LEVEL)))
	await SceneChanger.scene_loaded
	_level = get_tree().current_scene
	for hud in ["Timer", "DebugUi"]:
		var node := _level.get_node_or_null(hud)
		if node != null:
			node.set("visible", false)
	await _frames(SETTLE_FRAMES)
	for node in get_tree().root.find_children("*", "Node2D", true, false):
		if node is Pathfinder:
			node.debug_draw = false
	var player := GameManager.get_player()
	player.get_node("HazardDetector").set_deferred("monitoring", true)
	player.teleport(_take.start)
	player.abilities.set_all(PlayerAbilities.flags_from(_take.get("abilities", "")))
	_aim = _take.start + Vector2(60, -40)
	_aim_target = _aim
	_add_cursor()
	var rig: PlayerRig = player.get_node("Rig")
	rig.sense.aim = func() -> Vector2: return _aim
	rig.view.debug = options.get("debug", "off") == "on"
	rig.view.world_grid = options.get("grid", "body") == "world"
	_parse_shots()
	_add_camera()
	await _frames(SETTLE_FRAMES)
	_start_tick = Engine.get_physics_frames()
	print("TAKE_START_FRAME %d" % Engine.get_frames_drawn())


func _process(_delta: float) -> void:
	if _start_tick < 0:
		return
	var tick := Engine.get_physics_frames() - _start_tick
	while _next_event < _events.size() and _events[_next_event][0] <= tick:
		_apply(_events[_next_event])
		_next_event += 1
	if tick >= int(options.get("until", _take.ticks)):
		get_tree().quit()
	_place_cursor()
	if _shots.has(tick):
		_save_shot(tick)


func _physics_process(_delta: float) -> void:
	if _start_tick < 0:
		return
	_aim = _aim.lerp(_aim_target, AIM_FOLLOW)
	if _camera != null:
		_camera.global_position = _follow_point()
	var tick := Engine.get_physics_frames() - _start_tick
	if _stamp != null:
		_stamp.text = str(tick)
	if options.has("log") and tick % int(options.get("log", "10")) == 0:
		var player := GameManager.get_player()
		print("TICK %d %s %s %s" % [tick, player.global_position.round(), player.velocity.round(), player.fsm.current_state.state_name])


func _apply(event: Array) -> void:
	match event[1]:
		"press":
			Input.action_press(event[2])
		"release":
			Input.action_release(event[2])
		"aim":
			_aim_target = event[2]
		"shoot":
			_shoot(event[2])


## Like a click: the hook's own states see the button already held and the shot goes out after them.
func _shoot(target: Vector2) -> void:
	_aim_target = target
	var hook := GameManager.get_player().get_node("GrapplingHook")
	hook.fsm.current_state._is_button_held = true
	Input.action_press(&"grapple")
	var shooter := Shooter.new()
	shooter.target = target
	hook.add_child(shooter)


func _add_camera() -> void:
	var zoom := options.get("zoom", "game") as String
	if zoom == "game":
		return
	_camera = Camera2D.new()
	_camera.zoom = Vector2.ONE * float(zoom)
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_camera.position_smoothing_enabled = options.get("smooth", "on") == "on"
	_camera.position_smoothing_speed = 6.0
	_level.add_child(_camera)
	_camera.global_position = _follow_point()
	_camera.make_current()
	_camera.reset_smoothing()


func _follow_point() -> Vector2:
	if options.has("look"):
		var at := (options.get("look") as String).split_floats(",")
		return Vector2(at[0], at[1])
	return GameManager.get_player().global_position + CAMERA_LIFT


func _add_cursor() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	_cursor = Sprite2D.new()
	_cursor.texture = CURSOR
	var window := Vector2(get_window().size)
	_cursor.scale = Vector2.ONE * get_viewport().get_visible_rect().size.x / maxf(window.x, 1.0) * 1.5
	layer.add_child(_cursor)
	if options.get("stamp", "off") == "on":
		_stamp = Label.new()
		_stamp.position = Vector2(4, 2)
		layer.add_child(_stamp)
	add_child(layer)


func _place_cursor() -> void:
	_cursor.position = get_viewport().get_canvas_transform() * _aim


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


class Shooter extends Node:
	var target: Vector2

	func _physics_process(_delta: float) -> void:
		get_parent().create_hook(get_parent().global_position, target)
		queue_free()


func _parse_shots() -> void:
	for part in (options.get("shots", "") as String).split(",", false):
		var bounds := part.split("-")
		for tick in range(int(bounds[0]), int(bounds[bounds.size() - 1]) + 1):
			_shots[tick] = true


func _save_shot(tick: int) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var canvas := get_viewport().get_canvas_transform()
	var to_image := image.get_size().x / get_viewport().get_visible_rect().size.x
	var at: Vector2 = canvas * (GameManager.get_player().global_position + SHOT_CENTRE) * to_image
	var size := Vector2i((SHOT_WORLD * canvas.get_scale().x * to_image).round())
	var shot := image.get_region(Rect2i(Vector2i(at) - size / 2, size))
	shot.resize(int(SHOT_WORLD.x) * SHOT_ZOOM, int(SHOT_WORLD.y) * SHOT_ZOOM, Image.INTERPOLATE_NEAREST)
	shot.save_png("%s/%s_%03d.png" % [options.get("out", "/tmp"), options.get("take", "ground"), tick])
