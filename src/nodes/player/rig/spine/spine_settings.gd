class_name SpineSettings
extends Resource
## hz and damping are across and up, limits is how far a mass can be pulled out of its place (cells)

@export_group("Hips", "hips_")
@export var hips_hz := Vector2(11.0, 4.5)
@export var hips_damping := Vector2(0.8, 0.55)
@export var hips_limits := Rect2(-2.0, -2.0, 4.0, 5.5)
@export var hips_lowest := 3.5
@export_group("Chest", "chest_")
@export var chest_hz := Vector2(6.0, 6.5)
@export var chest_damping := Vector2(0.55, 0.6)
@export var chest_limits := Rect2(-4.0, -1.5, 8.0, 3.7)
@export_group("Head", "head_")
@export var head_hz := Vector2(4.5, 5.0)
@export var head_damping := Vector2(0.5, 0.45)
@export var head_limits := Rect2(-5.0, -1.0, 10.0, 3.0)
@export_group("Give", "give_")
## how far down hips, chest and head get with no floor to be pressed onto, and hanging or flung along, in cells
@export var give_air := Vector3(1.0, 0.7, 1.0)
@export var give_stretched := Vector3(2.0, 0.0, 1.0)
@export_group("Tilt", "tilt_")
@export var tilt_hz := 2.2
@export var tilt_damping := 0.4
@export_group("Turn", "turn_")
@export var turn_hz := 5.0
@export var turn_damping := 0.8
@export_group("Eyes", "eyes_")
@export var eyes_hz := 8.0
@export var eyes_damping := 0.8
## how far they go to look at something (cells)
@export var eyes_reach := Vector2(1.6, 1.5)
