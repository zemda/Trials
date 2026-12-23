class_name TurnsWithSet
extends Node2D
## What hangs in it turns over with the room its vista stands behind, about the line one sees the room turn about.

## y the view rests on there
@export var eye_level := -80.0

var _set: TurnedSet

@onready var _plane := get_viewport() as VistaPlane


func _ready() -> void:
	var region := (_plane.get_parent() as Vista).region
	for each: TurnedSet in LevelManager.of(self).find_children("*", "TurnedSet", true, false):
		if region.has_point(each.global_position):
			_set = each
			_set.went_back.connect(func() -> void: turn(_set.is_turned))
			turn(_set.is_turned)


func turn(is_turned: bool) -> void:
	scale.y = -1.0 if is_turned else 1.0
	position.y = 2.0 * (_set.global_position.y - eye_level * (1.0 - _plane.near_scale)) if is_turned else 0.0
