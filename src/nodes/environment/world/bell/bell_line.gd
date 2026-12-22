class_name BellLine
extends Node2D

const MAST := preload("res://assets/sprites/world/bell/bell_mast.svg")
const POST := preload("res://assets/sprites/world/bell/bell_post.svg")
# from the foot of the mast, in the picture of the post
const ARM := Vector2(15.0, -136.0)
const POST_ARM := Vector2(65.0, 18.0)
const ROPE := Color(0.16, 0.19, 0.19)
const ROPE_LIT := Color(0.36, 0.41, 0.4)
const SAG := 9.0
const HIGH := 24.0
const BENDS := 14

@export var knot := Vector2(0.0, -20.0)

var masts := Vector2.ZERO
var feet := 0.0


func _draw() -> void:
	if masts == Vector2.ZERO and feet == 0.0:
		_rope(knot + Vector2.UP * HIGH, knot, 0.0)
		return
	if masts == Vector2.ZERO:
		draw_texture(POST, knot - POST_ARM)
		return
	for x: float in [masts.x, masts.y]:
		var foot := Vector2(x, feet)
		draw_texture(MAST, foot - Vector2(MAST.get_width() * 0.5, MAST.get_height()))
		_rope(foot + Vector2(ARM.x * -signf(x), ARM.y), knot, SAG)
		_rope(foot + Vector2(ARM.x * signf(x), ARM.y), foot + Vector2(34.0 * signf(x), 0.0), 0.0)


func _rope(from: Vector2, to: Vector2, sag: float) -> void:
	var line := PackedVector2Array()
	for i in BENDS + 1:
		var t := float(i) / BENDS
		line.append(from.lerp(to, t) + Vector2(0.0, 4.0 * sag * t * (1.0 - t)))
	draw_polyline(line, ROPE, 3.0)
	draw_polyline(line, ROPE_LIT, 1.0)
