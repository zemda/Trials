extends Node
## plays one scripted take, so a movie run is repeatable

const LEVEL := "res://tests/fixtures/rig_demo.tscn"
## after everything that moves this tick, so the camera sees where it ended up
const AFTER_RIG := 200
const SHRINE_SCENE := preload("res://nodes/enemy/echo/EchoShrine.tscn")
const Takes := preload("res://tests/tools/rig/takes.gd")
const CURSOR := preload("res://assets/cursor/4.png")
const Stage := preload("res://tests/tools/rig/stage.gd")
const FrameRecorder := preload("res://tests/tools/rig/frame_recorder.gd")
const StillShots := preload("res://tests/tools/rig/still_shots.gd")
const SETTLE_FRAMES := 30
const AIM_FOLLOW := 0.12
const CAMERA_LIFT := Vector2(0.0, -18.0)

signal finished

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
var _stills: StillShots
var _ghost: GhostPlayback
var _ghost_lead := 0.18
var _recorder: FrameRecorder
var _gaze := Vector2.INF
var _traced := ""
var _done := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = AFTER_RIG
	get_window().always_on_top = false
	seed(7)
	GameOptions.set_screen_shake_enabled(false)
	GameOptions.set_ghost_enabled(false)
	GameOptions.set_rig_enabled(options.get("rig", "off") == "on")
	_take = Takes.find(options.get("take", "ground"))
	_events = _take.events
	if _recording():
		# smooth motion stays on, the rig only restarts after a respawn with it
		GameOptions.set_depth_quality(DepthQuality.OFF)
	var level_path: String = _take.get("level", Stage.LEVEL if _take.has("stage") else LEVEL)
	GameManager.start_session(RunSession.new(RunSession.Mode.FULL_RUN, LevelCatalog.route_from(level_path)))
	await SceneChanger.scene_loaded
	_level = get_tree().current_scene
	for hud in ["Timer", "DebugUi"]:
		var node := _level.get_node_or_null(hud)
		if node != null:
			node.set("visible", false)
	if _take.has("stage"):
		Stage.build(_level, _take.stage, _take.start)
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
	_gaze = _take.get("gaze", Vector2.INF)
	if _gaze != Vector2.INF:
		_aim = _take.start + _gaze
		_aim_target = _aim
	if options.get("cursor", "off" if _recording() else "on") == "on":
		_add_cursor()
	var rig: PlayerRig = player.get_node("Rig")
	rig.sense.aim = func() -> Vector2: return _aim
	rig.view.debug = options.get("debug", "off") == "on"
	rig.view.world_grid = options.get("grid", "body") == "world"
	_stills = StillShots.new()
	add_child(_stills)
	_stills.setup(options)
	if _take.get("replay", false):
		await _setup_replay(player)
	if _recording():
		_recorder = FrameRecorder.new()
		add_child(_recorder)
		_recorder.setup(_level, _take, "%s/%s" % [options.record, options.get("take", "ground")])
	else:
		_add_camera()
	await _frames(SETTLE_FRAMES)
	# idle breathing and random effects must not depend on what ran before
	rig.input.tick = 0
	seed(7)
	_start_tick = Engine.get_physics_frames()
	print("TAKE_START_FRAME %d" % Engine.get_frames_drawn())


func _setup_replay(player: Player) -> void:
	var rec := PartRecorder.new(player)
	rec.begin(0.0, 2.0 / Engine.physics_ticks_per_second)
	var start_tick := Engine.get_physics_frames()
	var idx := 0
	for i in int(_take.ticks):
		var tick := Engine.get_physics_frames() - start_tick
		while idx < _events.size() and _events[idx][0] <= tick:
			_apply(_events[idx])
			idx += 1
		await get_tree().physics_frame
		if i % 2 == 0:
			rec.sample()
	for action in [&"move_right", &"move_left", &"move_up", &"dash"]:
		Input.action_release(action)
	player.teleport(_take.start)
	player.velocity = Vector2.ZERO
	await _frames(4)
	_ghost = GhostPlayback.new()
	_level.add_child(_ghost)
	_ghost.setup(GhostTape.new([rec.take().pack()]), player)
	_ghost.set_manual_time(_ghost_lead)
	var shrine := SHRINE_SCENE.instantiate() as EchoShrine
	shrine.position = _take.start + Vector2(20.0, 0.0)
	shrine.delay = 0.25
	shrine.grace = 0.12
	_level.add_child(shrine)
	await _frames(4)


func _recording() -> bool:
	return options.has("record")


func _process(_delta: float) -> void:
	if _start_tick < 0 or _done:
		return
	var tick := Engine.get_physics_frames() - _start_tick
	while _next_event < _events.size() and _events[_next_event][0] <= tick:
		_apply(_events[_next_event])
		_next_event += 1
	if tick >= int(options.get("until", _take.ticks)):
		_done = true
		finished.emit()
		return
	if _recorder != null:
		_recorder.shoot(tick)
	if _cursor != null:
		_place_cursor()
	_stills.shoot(tick)


func _physics_process(_delta: float) -> void:
	if _start_tick < 0 or _done:
		return
	var player := GameManager.get_player()
	if _gaze != Vector2.INF:
		_aim_target = player.global_position + _gaze
	_aim = _aim.lerp(_aim_target, AIM_FOLLOW)
	if _camera != null:
		_camera.global_position = _follow_point()
	var tick := Engine.get_physics_frames() - _start_tick
	if _ghost != null:
		_ghost.set_manual_time(_ghost_lead + float(tick) / float(Engine.physics_ticks_per_second))
	if _stamp != null:
		_stamp.text = str(tick)
	if options.has("log") and tick % int(options.get("log", "10")) == 0:
		print("TICK %d %s %s %s" % [tick, player.global_position.round(), player.velocity.round(), player.fsm.current_state.state_name])
	if options.has("trace"):
		_trace(player, tick)


func _trace(player: Player, tick: int) -> void:
	var rig: PlayerRig = player.get_node("Rig")
	var now := "%s/%s hook%d%s%s" % [player.fsm.current_state.state_name, rig.wanted_mode(), rig.input.hook,
			" rope" if player.is_attached_to_rope else "", " dead" if player.is_dead else ""]
	if now != _traced:
		_traced = now
		print("  %d %s at %s v %s" % [tick, now, player.global_position.round(), player.velocity.round()])


func _apply(event: Array) -> void:
	match event[1]:
		"gaze":
			_gaze = event[2]
		"knockback":
			GameManager.get_player().knockback(event[2], event[3])
		"press":
			Input.action_press(event[2], event[3] if event.size() > 3 else 1.0)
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
		await get_tree().physics_frame


class Shooter extends Node:
	var target: Vector2

	func _physics_process(_delta: float) -> void:
		get_parent().create_hook(get_parent().global_position, target)
		queue_free()
