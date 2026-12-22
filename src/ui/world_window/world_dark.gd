class_name WorldDark
extends Node2D

const SINK := 0.12
const RISE := 0.7
const TINTING := 0.25
const OPEN_RADIUS := 1060.0
const LINE_GONE := 0.25

@export var wanderer: Wanderer

var light := 0.0:
	set(value):
		light = value
		visible = light < 1.0
		set_process(visible)
		_line.modulate.a = 1.0 - minf(light / LINE_GONE, 1.0)
		(_black.material as ShaderMaterial).set_shader_parameter(&"radius", light * OPEN_RADIUS)

## px at the right of the view that the line does not reach
var rows := 0.0

var _shining: Tween
var _tinting: Tween

@onready var _black: ColorRect = $Black
@onready var _line: Sprite2D = $Line


func close(seconds := SINK) -> void:
	_shine(0.0, seconds, Tween.EASE_IN_OUT, Tween.TRANS_SINE)


func open(edge: Color) -> void:
	if _tinting != null:
		_tinting.kill()
	_tinting = create_tween()
	_tinting.tween_property(_line, "self_modulate", edge, TINTING)
	_shine(1.0, RISE, Tween.EASE_OUT, Tween.TRANS_CUBIC)


func _shine(to: float, seconds: float, easing: Tween.EaseType, course: Tween.TransitionType) -> void:
	if _shining != null:
		_shining.kill()
	_shining = create_tween().set_ease(easing).set_trans(course)
	_shining.tween_property(self, "light", to, seconds)


func _process(_delta: float) -> void:
	position = wanderer.feet()
	_line.region_rect.position.x = position.x - wanderer.origin.x
	var view := get_viewport()
	var end := view.get_canvas_transform().affine_inverse() * Vector2(view.get_visible_rect().size.x - rows, 0.0)
	(_line.material as ShaderMaterial).set_shader_parameter(&"end", end.x - position.x)
