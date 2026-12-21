extends Node
## Plays one scripted take of the demo level and quits, so a movie run is repeatable.

const LEVEL := "res://tests/fixtures/rig_demo.tscn"
const SHRINE_SCENE := preload("res://nodes/enemy/echo/EchoShrine.tscn")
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
var _ghost: GhostPlayback
var _ghost_lead := 0.18


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().always_on_top = false
	seed(7)
	GameOptions.set_screen_shake_enabled(false)
	GameOptions.set_ghost_enabled(false)
	GameOptions.set_rig_enabled(options.get("rig", "off") == "on")
	_take = Takes.ALL[options.get("take", "ground")]
	_events = _take.events
	GameManager.start_session(RunSession.new(RunSession.Mode.FULL_RUN, LevelCatalog.route_from(_take.get("level", LEVEL))))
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
	player.abilities.set_all(AbilityCatalog.flags_from(_take.get("abilities", "")))
	_aim = _take.start + Vector2(60, -40)
	_aim_target = _aim
	_add_cursor()
	var rig: PlayerRig = player.get_node("Rig")
	rig.sense.aim = func() -> Vector2: return _aim
	rig.view.debug = options.get("debug", "off") == "on"
	rig.view.world_grid = options.get("grid", "body") == "world"
	_parse_shots()
	if _take.get("replay", false):
		await _setup_replay(player)
	_add_camera()
	await _frames(SETTLE_FRAMES)
	_start_tick = Engine.get_physics_frames()
	print("TAKE_START_FRAME %d" % Engine.get_frames_drawn())


func _setup_replay(player: Player) -> void:
	var rec := GhostRecorder.new()
	rec.setup(player)
	var start_tick := Engine.get_physics_frames()
	var idx := 0
	var next_sample := 0.0
	for i in int(_take.ticks):
		var tick := Engine.get_physics_frames() - start_tick
		while idx < _events.size() and _events[idx][0] <= tick:
			_apply(_events[idx])
			idx += 1
		await get_tree().physics_frame
		var t := float(Engine.get_physics_frames() - start_tick) / float(Engine.physics_ticks_per_second)
		if t >= next_sample:
			rec.sample(t)
			next_sample += 1.0 / GhostRecorder.SAMPLE_RATE
	for action in [&"move_right", &"move_left", &"move_up", &"dash"]:
		Input.action_release(action)
	var recorded := rec.finish(float(_take.ticks) / float(Engine.physics_ticks_per_second))
	rec.free()
	player.teleport(_take.start)
	player.velocity = Vector2.ZERO
	await _frames(4)
	_ghost = GhostPlayback.new()
	_level.add_child(_ghost)
	_ghost.setup(GhostRun.from_bytes(recorded.to_bytes()), player)
	_ghost.set_manual_time(_ghost_lead)
	var shrine := SHRINE_SCENE.instantiate() as EchoShrine
	shrine.position = _take.start + Vector2(20.0, 0.0)
	shrine.delay = 0.25
	shrine.grace = 0.12
	_level.add_child(shrine)
	await _frames(4)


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
	if _ghost != null:
		_ghost.set_manual_time(_ghost_lead + float(tick) / float(Engine.physics_ticks_per_second))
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
		"key":
			_tap_key(event[2])


func _tap_key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	Input.parse_input_event(key)
	var up := key.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)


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
	RenderingServer.force_draw(false)
	var image := get_viewport().get_texture().get_image()
	if options.has("full"):
		var view := get_viewport().get_visible_rect().size * float(options.get("full"))
		image.resize(int(view.x), int(view.y), Image.INTERPOLATE_LANCZOS)
		image.save_png("%s/%s_%03d.png" % [options.get("out", "/tmp"), options.get("take", "ground"), tick])
		return
	var canvas := get_viewport().get_canvas_transform()
	var to_image := image.get_size().x / get_viewport().get_visible_rect().size.x
	var at: Vector2 = canvas * (GameManager.get_player().global_position + SHOT_CENTRE) * to_image
	var world_size := SHOT_WORLD
	if options.has("crop"):
		var parts := (options.get("crop") as String).split_floats(",")
		world_size = Vector2(parts[0], parts[1])
	var zoom := int(options.get("shot_zoom", str(SHOT_ZOOM)))
	var size := Vector2i((world_size * canvas.get_scale().x * to_image).round())
	var shot := image.get_region(Rect2i(Vector2i(at) - size / 2, size))
	shot.resize(int(world_size.x) * zoom, int(world_size.y) * zoom, Image.INTERPOLATE_NEAREST)
	shot.save_png("%s/%s_%03d.png" % [options.get("out", "/tmp"), options.get("take", "ground"), tick])
