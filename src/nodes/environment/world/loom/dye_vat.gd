class_name DyeVat
extends Node2D
## an empty vat with a rest of its dye. It shoots up behind him who is wound across, a picture that harms nobody

signal passed(vat: DyeVat, wound: bool)

const FRAMES_A_SECOND := 14.0
const STRENGTHS := 3
const POOL_RATE := 5.0

@export var dye := Color(0.72, 0.47, 0.86)
## the lamp that shows whether it has shot up
@export var lamp: CanvasItem

var _clock := 0.0
var _shot := -1.0
var _lit := false
var _light := 0.0

@onready var _pool: Sprite2D = $Pool
@onready var _shine: Sprite2D = $Shine
@onready var _gush: Sprite2D = $Gush
@onready var _cue: SoundCue = $Cue


func _ready() -> void:
	_clock = position.x
	for part: Sprite2D in [_pool, _gush]:
		part.self_modulate = dye
	_show()


func shoot(strength: int) -> void:
	_shot = 0.0
	_lit = true
	_light = 1.6
	_gush.frame_coords = Vector2i(0, clampi(strength, 1, STRENGTHS) - 1)
	_cue.say(&"gush", [0.55, 0.85, 1.25][_gush.frame_coords.y])
	_show()


func dim() -> void:
	_lit = false


func reset() -> void:
	_shot = -1.0
	_light = 0.0
	dim()
	_show()


func _process(delta: float) -> void:
	_clock += delta
	if _shot >= 0.0:
		_shot += delta * FRAMES_A_SECOND
		if _shot >= _gush.hframes:
			_shot = -1.0
		else:
			_gush.frame_coords.x = int(_shot)
	_light = lerpf(_light, 0.7 if _lit else 0.0, minf(delta * 3.0, 1.0))
	_show()


func _show() -> void:
	_gush.visible = _shot >= 0.0
	_pool.frame = int(_clock * POOL_RATE) % _pool.vframes
	_shine.self_modulate = Color(dye, 0.34 + 0.07 * sin(_clock * 1.3) + 0.5 * _light)
	if lamp:
		lamp.self_modulate = dye.lightened(0.25) if _lit else dye.darkened(0.72)


func _on_middle_body_entered(body: Node2D) -> void:
	if body is Player:
		passed.emit(self, body.fsm.current_state.state_name == &"HAULED")
