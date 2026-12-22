class_name RoadLips
extends MouthLook
## two lips in the floor: shut they are the road, open they hang into the pit

@onready var _lips: Array[HangingLid] = [$Left, $Right]


func pose(shut: float, shake: float) -> void:
	if shut == _shut and shake == _shake:
		return
	_shut = shut
	_shake = shake
	for lip in _lips:
		lip.pose(1.0 - shut, shake)


func _draw() -> void:
	pass
