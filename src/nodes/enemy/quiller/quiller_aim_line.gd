class_name QuillerAimLine
extends Node2D

const COLOR := Color(1.0, 0.4, 0.25)
const REACH := 400.0

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _fade: float = 0.0


func _init() -> void:
	visible = false
	top_level = true


## draws from a point along a direction up to the first wall, fade 0..1 brightens it
func show_line(from: Vector2, direction: Vector2, fade: float) -> void:
	var query := PhysicsRayQueryParameters2D.create(from, from + direction * REACH, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	_from = from
	_to = hit.get("position", from + direction * REACH)
	_fade = fade
	visible = true
	queue_redraw()


func clear() -> void:
	visible = false


func _draw() -> void:
	draw_line(_from, _to, Color(COLOR, 0.25 + 0.5 * _fade), 1.0)
