class_name RoadRing
extends MuscleRing
## a ring that is the road: open, its halves hang down, so nobody takes them for ground

@onready var _halves: Array[HangingLid] = [$Left, $Right]


func _lay_out() -> void:
	var shake := sin(_heart.age * 90.0) * SHAKE if _heart.is_trembling() else 0.0
	for half in _halves:
		half.pose(clampf(_open, 0.0, 1.0), shake)
