class_name VideoPanel
extends SettingsPanel

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3456, 2234),
	Vector2i(3840, 2160),
	Vector2i(4112, 2658),
]

@onready var _fullscreen: CheckButton = $Video/FullscreenButton
@onready var _vsync: CheckButton = $Video/VSyncButton
@onready var _ghost: CheckButton = $Video/GhostButton
@onready var _rig: CheckButton = $Video/RigButton
@onready var _shake: CheckButton = $Video/ShakeButton
@onready var _smooth: CheckButton = $Video/SmoothButton
@onready var _depth: OptionButton = $Video/DepthOption
@onready var _resolution: OptionButton = $Video/ResolutionOption


func _ready() -> void:
	_resolution.add_item("Default", 0)
	var screen_size := DisplayServer.screen_get_size()
	for i in RESOLUTIONS.size():
		if RESOLUTIONS[i].x <= screen_size.x and RESOLUTIONS[i].y <= screen_size.y:
			_resolution.add_item("%dx%d" % [RESOLUTIONS[i].x, RESOLUTIONS[i].y], i + 1)
	for quality_name in DepthQuality.NAMES:
		_depth.add_item(quality_name)
	_fullscreen.toggled.connect(_on_fullscreen_toggled)
	_resolution.item_selected.connect(_on_resolution_selected)
	apply_saved()
	show_saved()


func apply_saved() -> void:
	_apply_window()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if GameOptions.vsync() else DisplayServer.VSYNC_DISABLED)


func show_saved() -> void:
	_fullscreen.set_pressed_no_signal(GameOptions.fullscreen())
	_vsync.button_pressed = GameOptions.vsync()
	_ghost.button_pressed = GameOptions.ghost_enabled()
	_rig.button_pressed = GameOptions.rig_enabled()
	_shake.button_pressed = GameOptions.screen_shake_enabled()
	_smooth.button_pressed = GameOptions.smooth_motion_enabled()
	_depth.selected = GameOptions.depth_quality()
	_resolution.selected = GameOptions.resolution_index()


func save() -> void:
	GameOptions.set_fullscreen(_fullscreen.button_pressed)
	GameOptions.set_vsync(_vsync.button_pressed)
	GameOptions.set_ghost_enabled(_ghost.button_pressed)
	GameOptions.set_rig_enabled(_rig.button_pressed)
	GameOptions.set_screen_shake_enabled(_shake.button_pressed)
	GameOptions.set_smooth_motion_enabled(_smooth.button_pressed)
	GameOptions.set_depth_quality(_depth.selected)
	GameOptions.set_resolution_index(_resolution.selected)
	apply_saved()


func _apply_window() -> void:
	if GameOptions.fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var screen_size := DisplayServer.screen_get_size()
	var size := Vector2i((screen_size.y / 18) * 16, screen_size.y / 2)
	var index := GameOptions.resolution_index()
	if index > 0 and index <= RESOLUTIONS.size():
		if RESOLUTIONS[index - 1].x <= screen_size.x and RESOLUTIONS[index - 1].y <= screen_size.y:
			size = RESOLUTIONS[index - 1]
		else:
			GameOptions.set_resolution_index(0)
			_resolution.selected = 0
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen_size - size) / 2)


func _on_fullscreen_toggled(on: bool) -> void:
	GameOptions.set_fullscreen(on)
	_apply_window()


func _on_resolution_selected(index: int) -> void:
	GameOptions.set_resolution_index(index)
	_apply_window()
