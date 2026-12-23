class_name RoadRing
extends MuscleRing
## a ring that is the road: open, its halves hang down, so nobody takes them for ground

@onready var _halves: Array[HangingLid] = [$Left, $Right]


func _lay_out() -> void:
	var shake := _shake()
	for half in _halves:
		half.pose(clampf(_open, 0.0, 1.0), shake)
