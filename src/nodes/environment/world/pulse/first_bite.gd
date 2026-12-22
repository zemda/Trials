class_name FirstBite
extends Node2D
## The mouth he fell into still stands open, then it shuts on the daylight for good.

signal shut

@export var shake := 11.0
@export var shake_time := 0.5


func bite() -> void:
	GameManager.get_player().camera.shake(shake, shake_time)
	shut.emit()
	queue_free()
