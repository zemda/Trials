class_name GorgonRay
extends Node2D
## Her look as the shield throws it back, for a moment.

const GOLD := Color(1.0, 0.86, 0.45)
const CORE := Color(1.0, 0.97, 0.86)

@export_range(0.05, 2.0, 0.05) var lasts := 0.45

var _from := Vector2.ZERO
var _to := PackedVector2Array()
var _left := 0.0


func _ready() -> void:
	set_process(false)


## everywhere
func fly(from: Vector2, to: PackedVector2Array) -> void:
	_from = to_local(from)
	_to = to
	for i in _to.size():
		_to[i] = to_local(_to[i])
	_left = lasts
	set_process(true)
	queue_redraw()


func stop() -> void:
	_left = 0.0
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		stop()
	queue_redraw()


func _draw() -> void:
	if _left <= 0.0:
		return
	var strong := _left / lasts
	for end in _to:
		draw_line(_from, end, Color(GOLD, 0.35 * strong), 14.0 * strong)
		draw_line(_from, end, Color(CORE, strong), 3.0)
