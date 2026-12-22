class_name ForegroundFade
extends Node2D

const VIEW_MARGIN := 64.0
# the tile a piece is anchored to touches its area without being covered
const GROUND_SLACK := 3.0

## What this piece covers, in its own space.
@export var area := Rect2(-16.0, 0.0, 32.0, 64.0)
## The same in smaller rects when much of the area is open, empty when it is full.
@export var parts: Array[Rect2] = []
@export_range(0.0, 1.0) var faded_alpha := 0.2
@export var margin := 14.0
@export var fade_speed := 8.0
## Slower than the fade out so a piece never pops back in.
@export var return_speed := 1.5

var watch: ForegroundWatch


func _ready() -> void:
	set_process(watch != null)


func _process(delta: float) -> void:
	var view := DepthPlane.view_rect(get_viewport())
	var screen := _screen_area()
	if not screen.intersects(view.grow(VIEW_MARGIN)):
		return
	var target := faded_alpha if watch.hides(screen) else 1.0
	if not screen.intersects(view):
		modulate.a = target
		return
	modulate.a = lerpf(modulate.a, target, 1.0 - exp(-(fade_speed if target < modulate.a else return_speed) * delta))


## anywhere in the level, for the moment it is placed
func is_covered() -> bool:
	return watch.covers(_screen_area()) or watch.covers_ground((global_transform * area).grow(-GROUND_SLACK))


func _screen_area() -> Rect2:
	return (global_transform * area).grow(margin)
