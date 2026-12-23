class_name ThreadTone
extends SoundLoop
## The thread rings as long as he runs on it.

@export var thread: HeelThread


func _physics_process(_delta: float) -> void:
	var player := thread.stage.player
	var is_on := thread.age >= 0 and thread.line.carries(player)
	if is_on:
		global_position = player.global_position
	turn(is_on)
