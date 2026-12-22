class_name BlinkingEye
extends Node2D
## the beast's own eye: a beat closes it for a moment, whatever looks in can ask to be told

signal blinked

const WHITE := Color(0.5, 0.52, 0.55)
const FOG := Color(0.66, 0.68, 0.7)
const LID := Color(0.3, 0.3, 0.33)
const RIM := Color(0.85, 0.85, 0.88)
const SHUTS := 0.12
const OPENS := 0.4
const POINTS := 24
const GROUP := &"blinking_eyes"

## px from the middle to the corner and to the top
@export var half := Vector2(160.0, 72.0)

var _heart: Heartbeat
var _lids := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_heart = Heartbeat.of(self)
	_heart.beat.connect(blinked.emit)
	_heart.beat.connect(set_process.bind(true))
	set_process(false)


func _process(_delta: float) -> void:
	var age := _heart.age
	var lids := clampf(minf(age / SHUTS, 1.0 - (age - SHUTS) / OPENS), 0.0, 1.0)
	if lids != _lids:
		_lids = lids
		queue_redraw()
	if age >= SHUTS + OPENS:
		set_process(false)


func _draw() -> void:
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var edge := PackedVector2Array()
	for i in POINTS + 1:
		var x := -half.x + 2.0 * half.x * i / POINTS
		var bulge := half.y * (1.0 - pow(x / half.x, 2.0))
		upper.append(Vector2(x, -bulge))
		lower.append(Vector2(x, bulge))
		edge.append(Vector2(x, -bulge + 2.0 * bulge * _lids))
	draw_polyline(upper, RIM, 3.0)
	draw_polyline(lower, RIM, 3.0)
	for i in POINTS:
		var open := PackedVector2Array([edge[i], edge[i + 1], lower[i + 1], lower[i]])
		var shut := PackedVector2Array([upper[i], upper[i + 1], edge[i + 1], edge[i]])
		for part: Array in [[open, FOG], [shut, LID]]:
			var points: PackedVector2Array = part[0]
			if not Geometry2D.triangulate_polygon(points).is_empty():
				draw_colored_polygon(points, part[1])
	draw_polyline(edge, RIM, 2.0)
