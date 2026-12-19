class_name TrapState
extends FSMState

var ticks: int = 0


func enter() -> void:
	ticks = 0
	super()


func is_lethal() -> bool:
	return false


func pose() -> void:
	pass
