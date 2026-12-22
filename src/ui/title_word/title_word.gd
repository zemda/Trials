class_name TitleWord
extends Node2D
## the name of the game in stone, its origin is the ground in the gap where the I broke off

signal heart_beat

@export var lights: Array[ShaderMaterial]
## what is left of the I: half its width, and how high he stands on it
@export var stump := Vector2(11.0, 13.0)

@export_group("Light")
## how far it has come from the gap, 1 at both ends of the word
@export var front := 1.3:
	set(value):
		front = value
		_shine(&"front", value)
@export var level := 1.0:
	set(value):
		level = value
		_shine(&"level", value)
## a faint wave on lit edges
@export var pulse := -1.0:
	set(value):
		pulse = value
		_shine(&"pulse", value)

var is_awake := true

@onready var _show: AnimationPlayer = $Show


func go_dark() -> void:
	is_awake = false
	_show.play(&"dark")
	_show.advance(0.0)


## a heartbeat, then the light runs from the gap to both ends
func wake() -> void:
	is_awake = true
	_show.play(&"wake")
	_show.queue(&"awake")


## no time to watch it
func hurry() -> void:
	if _show.current_animation == &"wake":
		light_up()


func light_up() -> void:
	is_awake = true
	_show.play(&"lit")
	_show.queue(&"awake")


func fade() -> void:
	is_awake = false
	_show.play(&"fade")
	_show.queue(&"dark")


func _beat() -> void:
	heart_beat.emit()


func _shine(parameter: StringName, value: float) -> void:
	for material_lit in lights:
		material_lit.set_shader_parameter(parameter, value)
