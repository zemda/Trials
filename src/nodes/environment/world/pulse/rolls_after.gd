class_name RollsAfter
extends Node

const SWING := 5.2
const FADE := 2.5
const TALLEST := 0.59
const OVER := 2.4

## degrees
@export var lag := 30.0
@export var delay := 0.0

var _age := OVER

@onready var _sheet: Node2D = get_parent()


func _ready() -> void:
	set_process(false)
	var halls := TurningHalls.of(self)
	if halls != null:
		halls.turned.connect(_start)


func _start() -> void:
	if not can_process():
		return
	_age = -delay
	set_process(true)


func _process(delta: float) -> void:
	_age += delta
	var late := maxf(_age, 0.0)
	_lean(0.0 if _age > OVER else deg_to_rad(lag) * sin(SWING * late) * exp(-FADE * late) / TALLEST)
	set_process(_age <= OVER)


func _lean(angle: float) -> void:
	_sheet.rotation = angle
