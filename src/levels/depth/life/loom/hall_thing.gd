class_name HallThing
extends Sprite2D

@export var hours: HallHours
@export var from := Vector2i.ZERO
@export var until := Vector2i(99, 0)


func _ready() -> void:
	hours.darkest.connect(_look_at_the_hour)
	_look_at_the_hour()


func _look_at_the_hour() -> void:
	visible = hours.is_past(from) and not hours.is_past(until)
