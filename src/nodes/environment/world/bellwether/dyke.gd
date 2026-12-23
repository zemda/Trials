class_name Dyke
extends Node2D

# the top of the leap is over its middle
const EARLY := HouseHeave.LEAP * 0.5

@export var land: SlidingLand
## these do not leap over it
@export var spares: Array[WalkingHouse] = []

var _herd: Array[Node] = []
var _ahead := PackedByteArray()


func _ready() -> void:
	process_physics_priority = -10
	_herd = get_tree().get_nodes_in_group(WalkingHouse.GROUP)
	_ahead.resize(_herd.size())


func _physics_process(_delta: float) -> void:
	if not visible:
		return
	var x := global_position.x - land.speed * EARLY
	for i in _herd.size():
		var house := _herd[i] as WalkingHouse
		var ahead := int(x > house.at.x)
		if _ahead[i] and not ahead and house.land == land and not house in spares:
			house.leap()
		_ahead[i] = ahead
