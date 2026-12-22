class_name WeaverState
extends FSMState

@export_group("Look")
## how far her jaws are open, how bright her eyes, and breaths in a second
@export var gape := 0.1
@export var bright := 1.0
@export var pants := 0.22

var weaver: Weaver:
	get:
		return host as Weaver
