class_name UnderShade
extends Sprite2D
## The dark under what has become the ceiling.

@export var house: TurnedSet


func _ready() -> void:
	house.went_back.connect(_follow)
	_follow()


func _follow() -> void:
	visible = house.is_turned
