class_name ThreadLight
extends Node
## sends light through all threads that share a material, outwards from one spot

const LASTS := 2.6
const AGE := &"age"

@export var threads: ShaderMaterial

var _age := LASTS


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	reset()


func run_from(spot: Vector2) -> void:
	_age = 0.0
	threads.set_shader_parameter(&"from", spot)
	set_process(true)


func reset() -> void:
	_age = LASTS
	threads.set_shader_parameter(AGE, LASTS)
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	threads.set_shader_parameter(AGE, _age)
	if _age >= LASTS:
		set_process(false)
