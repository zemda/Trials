class_name WardingEye
extends Sprite2D
## A bronze eye let into the stone under one of her spots. It stands open as long as her look can be thrown back from there.

enum { OPEN, SHUT }

@export var spot: GorgonSpot
## shut until her look was thrown back from all of these
@export var after: Array[GorgonSpot] = []


func _ready() -> void:
	for one: GorgonSpot in after + [spot]:
		one.flag.visibility_changed.connect(_follow)
	_follow()


func _follow() -> void:
	frame = OPEN if not spot.is_used and after.all(func(one: GorgonSpot) -> bool: return one.is_used) else SHUT
