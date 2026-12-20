class_name ForegroundFade
extends Node2D

const VIEW_MARGIN := 64.0

## What this piece covers, in its own space.
@export var area := Rect2(-16.0, 0.0, 32.0, 64.0)
@export_range(0.0, 1.0) var faded_alpha := 0.2
@export var margin := 14.0
@export var fade_speed := 8.0

var watch: ForegroundWatch


func _ready() -> void:
	if watch == null:
		watch = get_tree().get_first_node_in_group(ForegroundWatch.GROUP) as ForegroundWatch


func _process(delta: float) -> void:
	var viewport := get_viewport()
	if not _screen_area().intersects(viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect().grow(VIEW_MARGIN)):
		return
	modulate.a = lerpf(modulate.a, faded_alpha if is_covered() else 1.0, 1.0 - exp(-fade_speed * delta))


func is_covered() -> bool:
	return watch != null and watch.covers(_screen_area())


func _screen_area() -> Rect2:
	return (global_transform * area).grow(margin)
