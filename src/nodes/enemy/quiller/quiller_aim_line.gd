class_name QuillerAimLine
extends Node2D
## where the shot will go. quiet, from the tip of the bolt to where it ends

const DEADLY := Color(0.361, 0.949, 0.69)
const REACH := 400.0
const QUIET := 0.42
## it turns to its deadly colour on the last stretch (px)
const LAST := 56.0

var _from := Vector2.ZERO
var _to := Vector2.ZERO


func _init() -> void:
	visible = false
	top_level = true


## along a direction up to the first wall
func show_line(from: Vector2, direction: Vector2) -> void:
	var query := PhysicsRayQueryParameters2D.create(from, from + direction * REACH, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var to: Vector2 = hit.get("position", from + direction * REACH)
	var tip := from + direction * minf(Quiller.TIP + 1.0, from.distance_to(to))
	if visible and tip == _from and to == _to:
		return
	_from = tip
	_to = to
	visible = true
	queue_redraw()


func clear() -> void:
	visible = false


func _draw() -> void:
	var quiet := Color(MapKit.edge_of(get_parent()), QUIET)
	var turns := _to.move_toward(_from, LAST)
	draw_polyline_colors([_from, turns, _to], [quiet, quiet, DEADLY], 1.0)
