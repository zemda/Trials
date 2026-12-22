class_name TurnsToBeat
extends Node

const NOTICES := 0.15

@export var turned: Texture2D
## s it stands and looks before it walks on
@export var looks := 3.2

var _age := 0.0

@onready var _walker: Strider = get_parent()
@onready var _aside := _walker.body


func _ready() -> void:
	Heartbeat.of(self).beat.connect(_start)
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	if _age >= looks:
		_walker.body = _aside
		_walker.set_process(true)
		set_process(false)
	elif _age >= NOTICES and _walker.is_processing():
		_walker.body = turned
		_walker.queue_redraw()
		_walker.set_process(false)


func _start() -> void:
	_age = 0.0
	set_process(true)
