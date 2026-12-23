class_name NewHome
extends Node
## from this flag on the house comes back to another place

@export var house: WalkingHouse
@export var flag: Checkpoint
@export var x := 0.0


func _init() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	flag.checkpoint_activated.connect(func(_flag: Checkpoint) -> void: house.move_home(x))


func reset() -> void:
	if flag.is_taken():
		house.settle(x)
