class_name ReplayPush
extends Node

var _press: SpikePress


func _init(press: SpikePress) -> void:
	_press = press


func _process(_delta: float) -> void:
	var copy := get_parent() as Node2D
	if not is_instance_valid(_press):
		set_process(false)
	# while the game runs the spikes must look as deadly as they are
	elif get_tree().paused and copy.is_visible_in_tree():
		_press.push_from(self, copy.global_position)
	else:
		_press.release(self)


func _exit_tree() -> void:
	if is_instance_valid(_press):
		_press.release(self)
