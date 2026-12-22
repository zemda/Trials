class_name FSMState
extends Node

signal transition_to(state_index: int)
@warning_ignore("unused_signal")
signal transition_to_default
signal transition_to_last
signal state_exiting_tree(state: FSMState)
signal entered
signal exited

var state_name: StringName
var state_index: int
var state_active := false
var is_exiting := false
var is_entering := false
var states: Dictionary
var host: Node


func enter() -> void:
	is_entering = true
	assert(states.size() > 2, "%s entered a machine without states" % name)
	_enter()
	is_entering = false
	state_active = true
	entered.emit()


func _enter() -> void:
	pass


func exit() -> void:
	is_exiting = true
	_exit()
	is_exiting = false
	state_active = false
	exited.emit()


func _exit() -> void:
	pass


func update(_delta: float) -> void:
	pass


func handle_transition() -> void:
	var next := _transition()
	if next == states.LAST:
		transition_to_last.emit()
	elif next != states.NONE:
		transition_to.emit(next)


func _transition() -> int:
	return states.NONE


## share of it that is over, for whoever draws the host
func progress() -> float:
	return 0.0


func is_busy() -> bool:
	return is_exiting or is_entering


func _exit_tree() -> void:
	state_exiting_tree.emit(self)
