class_name StageCut
extends Node2D
## What hides the scene while it is put back.

@warning_ignore("unused_signal")
signal landed
@warning_ignore("unused_signal")
signal fell
@warning_ignore("unused_signal")
signal rose


func fall() -> void:
	pass


func rise() -> void:
	pass


## at once, nobody waits for it
func open() -> void:
	pass


func close() -> void:
	pass


func is_closed() -> bool:
	return true
