extends Node
## saves the crop round one take once per tick
## the window is SCALE times the viewport, so nothing is resampled

const SCALE := 4
const BACKDROP := Color("17171d")
const VIEW := Vector2i(96, 64)
## keeps the floor under a standing figure in view
const LIFT := Vector2(0.0, -14.0)
## after every node has moved and queued its drawing
const LAST := 1000

var _camera := Camera2D.new()
var _size := VIEW
var _follow := "both"
var _centre := Vector2.ZERO
var _folder := ""
var _tick := -1
var _player_at := Vector2.ZERO
var _player_was := Vector2.ZERO


func setup(level: Node, take: Dictionary, folder: String) -> void:
	process_priority = LAST
	process_physics_priority = LAST
	_folder = folder + "/frames"
	DirAccess.make_dir_recursive_absolute(_folder)
	_size = take.get("view", VIEW)
	_follow = take.get("follow", "both")
	_centre = take.get("centre", take.start + LIFT)
	var window := level.get_window()
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(window.get_visible_rect().size) * SCALE
	for background in level.find_children("Background", "", false, false):
		background.set("visible", false)
	var layer := CanvasLayer.new()
	layer.layer = -100
	var fill := ColorRect.new()
	fill.color = BACKDROP
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fill)
	add_child(layer)
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(_camera)
	_camera.make_current()
	_player_at = GameManager.get_player().global_position
	_player_was = _player_at
	_aim_camera()


func shoot(tick: int) -> void:
	_tick = tick


func _physics_process(_delta: float) -> void:
	_player_was = _player_at
	_player_at = GameManager.get_player().global_position


func _process(_delta: float) -> void:
	if _tick >= 0:
		_shoot.call_deferred(_tick)
		_tick = -1


## the only place a recording draws, one tick of shader time each
func _shoot(tick: int) -> void:
	_aim_camera()
	RenderingServer.force_draw(false, 1.0 / Engine.physics_ticks_per_second)
	_save(tick)


## a frame on the tick shows the tick before
func _aim_camera() -> void:
	var at := _player_was + LIFT
	if _follow == "none":
		at = _centre
	elif _follow == "x":
		at.y = _centre.y
	_camera.global_position = at.round()
	_camera.force_update_scroll()


func _save(tick: int) -> void:
	var image := get_viewport().get_texture().get_image()
	var size := _size * SCALE
	var expected := Vector2i(get_viewport().get_visible_rect().size) * SCALE
	if image.get_size() != expected:
		printerr("RECORD_SIZE %s, expected %s" % [image.get_size(), expected])
		get_tree().quit(1)
		return
	image.get_region(Rect2i(image.get_size() / 2 - size / 2, size)).save_png("%s/%04d.png" % [_folder, tick])
