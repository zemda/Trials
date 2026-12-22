class_name TurnLight
extends CanvasLayer
## A dull red glow on the side that is down.

const REST := 0.4
const FLARE_TIME := 0.35
const DARK_TIME := 0.12
const DAWN_TIME := 0.3

@onready var _glow: TextureRect = $Glow
@onready var _dark: ColorRect = $Dark

var _tween: Tween


func _ready() -> void:
	_glow.modulate.a = REST
	point_down(false)


func point_down(over: bool) -> void:
	_glow.flip_v = over
	_glow.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if over else Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_KEEP_HEIGHT)


func flare() -> void:
	_begin().tween_property(_glow, ^"modulate:a", REST, FLARE_TIME).from(1.0)


func go_out() -> void:
	var dawn := _begin()
	_dark.modulate.a = 1.0
	_glow.modulate.a = REST
	dawn.tween_interval(DARK_TIME)
	dawn.tween_property(_dark, ^"modulate:a", 0.0, DAWN_TIME)


func _begin() -> Tween:
	if _tween != null:
		_tween.kill()
	_dark.modulate.a = 0.0
	_tween = create_tween().set_ease(Tween.EASE_OUT)
	return _tween
