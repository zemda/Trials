class_name Strand
extends Dangle
## A rope, loose with something at its end or tied to a second point. With a rail it is a rope bridge.

## where the other end is tied, zero leaves it loose
@export var tied_to := Vector2.ZERO
@export var length := 90.0
@export var links := 8
@export var color := Color(0.42, 0.33, 0.27)
@export var width := 1.0
## height of a second rope above the first, posts stand on every point
@export var rail := 0.0
## hangs at the loose end
@export var tip: Texture2D

var _rail_points := PackedVector2Array()


func _ready() -> void:
	for i in links:
		add_link(length / links)
	if tied_to != Vector2.ZERO:
		_body.pinned[links] = 1
		for i in range(1, links + 1):
			_body.points[i] = tied_to * i / links
			_body.previous[i] = _body.points[i]
	settle()
	_rail_points = points.duplicate()


func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


func _draw() -> void:
	draw_polyline(points, color, width)
	if rail > 0.0:
		for i in points.size():
			_rail_points[i] = points[i] + Vector2.UP * rail
			draw_line(points[i], _rail_points[i], color, 1.0)
		draw_polyline(_rail_points, color, 1.0)
	if tip != null:
		draw_set_transform(points[links], points[links - 1].angle_to_point(points[links]) - PI * 0.5)
		draw_texture(tip, Vector2(-tip.get_width() * 0.5, 0.0))
