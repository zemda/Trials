class_name ThreadWay
extends LampWay
## a taut thread to the near lamp instead of the dashes, its lamps hang on wires

const WIDTH := 1.5
const POINTS := 13
const LINEN := Color(1.0, 0.95, 0.85)

## from the near lamp to what its wire hangs from, in px
@export var eye := Vector2(0.0, -40.0)

## where the thread is tied on
var tip := Vector2.ZERO
## px its middle swings out of the line
var swing := 0.0:
	set(value):
		swing = value
		queue_redraw()

var _line := PackedVector2Array()


func _ready() -> void:
	_line.resize(POINTS)
	($Near/Wire as Line2D).set_point_position(1, eye)


func _draw() -> void:
	var end := to_local(_near.global_position)
	var aside := (end - tip).orthogonal().normalized() * swing
	for i in POINTS:
		var part := i / float(POINTS - 1)
		_line[i] = tip.lerp(end, part) + aside * 4.0 * part * (1.0 - part)
	draw_polyline(_line, LINEN, WIDTH)
