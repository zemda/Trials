class_name PlaneArt
extends Node2D

const Z_BEHIND := -3
const Z_YOURS := -1
const Z_FRONT := 6

@export var far_scale := 0.22
@export var near_scale := 2.6
## far things are paler than the dark behind them
@export var haze := Color(1.9, 2.1, 2.2, 0.5)
## white, seen only on your plane
@export var edge: CanvasItem
## lies where the thing will be long before it comes
@export var shadow: CanvasItem
@export var shadow_faint := 0.3

var source := Vector2.ZERO


func _ready() -> void:
	z_as_relative = false
	shadow.z_as_relative = false
	shadow.z_index = Z_BEHIND


func show_depth(depth: float) -> void:
	var behind := clampf(depth, 0.0, 1.0)
	var front := clampf(-depth, 0.0, 1.0)
	var grown := _perspective(far_scale, behind) if depth > 0.0 else _perspective(near_scale, front)
	scale = Vector2.ONE * grown
	position = source * (1.0 - grown)
	modulate = Color.WHITE.lerp(haze, sqrt(behind))
	modulate.a *= 1.0 - front
	z_index = Z_YOURS if depth == 0.0 else (Z_BEHIND if depth > 0.0 else Z_FRONT)
	shadow.modulate.a = lerpf(1.0, shadow_faint, behind) * (1.0 - front)


func show_edge(strength: float) -> void:
	edge.modulate.a = strength


func _perspective(end_scale: float, way: float) -> float:
	return 1.0 / (1.0 + (1.0 / end_scale - 1.0) * way)
