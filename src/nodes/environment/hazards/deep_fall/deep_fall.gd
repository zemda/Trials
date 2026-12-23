class_name DeepFall
extends Marker2D
## Whoever falls below it is dead once one of its flags is his. Till then the ground down there still belongs to his way.

@export var flags: Array[Checkpoint] = []
## px to its right
@export var width := 512.0

@onready var _player := GameManager.get_player()


func _physics_process(_delta: float) -> void:
	# a restart frees him while the level is still up
	if not is_instance_valid(_player):
		return
	var fallen := _player.global_position - global_position
	if fallen.y > 0.0 and fallen.x >= 0.0 and fallen.x <= width and flags.any(func(flag: Checkpoint) -> bool: return flag.is_taken()):
		_player.die()
