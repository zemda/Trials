class_name Jaw
extends Node2D
## the end of a level that has no way out: the lamp shows teeth all around, and they shut with his leap

signal area_level_completed

## ticks from the take-off until it is shut
const BITE := 72
## hopping on the spot brings it this near, then it shuts as well
const NEARLY := 0.4
const FLASH := 0.08
## seconds in the dark with his heart
const AFTER := 1.6
const HUD := &"hud"
const CHEST := Vector2(0.0, -16.0)

var _open := 1.0
var _open_before := 1.0
var _air := 0
var _bare := 0.0
var _law: WorldLaw
var _paints: Array[ShaderMaterial] = []
var _player: Player:
	get:
		return GameManager.get_player()

@onready var _lamp: LastLamp = $Lamp
@onready var _rows: Node2D = $Rows
@onready var _groan: ClockSound = $Groan
@onready var _slam: AudioStreamPlayer = $Slam


func _ready() -> void:
	add_to_group(LevelDoneArea.GROUP)
	add_to_group(LevelManager.RESETS)
	for row: Sprite2D in _rows.get_children():
		# the shader puts it into the view, so it must never be culled
		RenderingServer.canvas_item_set_custom_rect(row.get_canvas_item(), true, Rect2(-ViewQuad.FAR_AWAY, -ViewQuad.FAR_AWAY, 2.0 * ViewQuad.FAR_AWAY, 2.0 * ViewQuad.FAR_AWAY))
		if row.material not in _paints:
			_paints.append(row.material)
	_law = WorldLaw.of(self)
	_law.flow_changed.connect(_on_flow_changed)
	_law.passed.connect(_on_passed)
	_lamp.lit.connect(_wake.bind(true))
	reset()


func _exit_tree() -> void:
	get_tree().set_group(HUD, &"covered", false)


func _process(delta: float) -> void:
	var is_running := _law.flow > 0
	_bare = move_toward(_bare, float(is_running or _open == 0.0), delta / FLASH)
	var early := 1.0 - Engine.get_physics_interpolation_fraction()
	var open := _open_after(_air - early) if is_running else _open
	var chest := _player.global_position - _player.velocity * early / Engine.physics_ticks_per_second + CHEST
	_groan.loudness = linear_to_db(0.9 - 0.9 * open)
	for paint in _paints:
		paint.set_shader_parameter(&"open", open)
		paint.set_shader_parameter(&"meet", chest)
		paint.set_shader_parameter(&"lamp", _lamp.source())
		paint.set_shader_parameter(&"heading", _lamp.heading())
		paint.set_shader_parameter(&"power", _lamp.power)
		paint.set_shader_parameter(&"bare", _bare)


func _wake(on: bool) -> void:
	_rows.visible = on
	set_process(on)


func reset() -> void:
	_wake(false)
	_lamp.go_out()
	_open = 1.0
	_open_before = 1.0
	_bare = 0.0


func _on_flow_changed(flow: int) -> void:
	if flow > 0:
		_open_before = _open
		_air = 0
	elif _open < NEARLY and _open > 0.0 and not _player.is_dead:
		_shut()


func _on_passed(ticks: int) -> void:
	if ticks < 0 or not _lamp.is_lit or _open == 0.0:
		return
	_air += ticks
	_open = _open_after(_air)
	if _air >= BITE:
		_shut()


# it creeps up on him before it snaps
func _open_after(air: float) -> float:
	var part := clampf(air / BITE, 0.0, 1.0)
	return _open_before * (1.0 - 0.5 * pow(part, 1.5) - 0.5 * pow(part, 6.0))


func _shut() -> void:
	_open = 0.0
	# time stands, his heart is all there is
	_player.velocity = Vector2.ZERO
	_player.set_physics_process(false)
	_player.camera.shake(14.0, 0.5)
	_slam.play()
	get_tree().set_group(HUD, &"covered", true)
	await LoadingScreen.go_dark()
	await get_tree().create_timer(AFTER).timeout
	area_level_completed.emit()
