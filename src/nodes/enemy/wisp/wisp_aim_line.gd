class_name WispAimLine
extends Node2D
## where it will dart. dashes while it still follows him, a line from the moment it no longer does

const DEADLY := Color(0.361, 0.949, 0.69)
const FOLLOWS := 0.3
const STANDS := 0.62
## from its middle to the tip of its sting (px)
const TIP := 14.0
## it turns to its deadly colour on the last stretch (px)
const LAST := 56.0
const DASH := 4.0

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _stands := false


func _init() -> void:
	visible = false
	top_level = true


func show_line(from: Vector2, to: Vector2, stands: bool) -> void:
	var tip := from.move_toward(to, TIP)
	if visible and tip == _from and to == _to and stands == _stands:
		return
	_from = tip
	_to = to
	_stands = stands
	visible = true
	queue_redraw()


func clear() -> void:
	visible = false


func _draw() -> void:
	var edge := MapKit.edge_of(get_parent())
	if not _stands:
		draw_dashed_line(_from, _to, Color(edge, FOLLOWS), 1.0, DASH)
		return
	var quiet := Color(edge, STANDS)
	draw_polyline_colors([_from, _to.move_toward(_from, LAST), _to], [quiet, quiet, DEADLY], 1.0)
