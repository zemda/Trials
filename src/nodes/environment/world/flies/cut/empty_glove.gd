class_name EmptyGlove
extends Node2D
## A glove of the two up there, resting on its fingertips. When its string is gone it falls in on itself, nobody is in it.

const FALLS_FOR := 1.4
## s, the heap at its feet is all there
const HEAPS_IN := 0.85
## s until its ends are all behind
const TRAILS_IN := 0.3

@export var is_right := false

var _time := -1.0

@onready var _cloth: Sprite2D = $Cloth
@onready var _heap: Sprite2D = $Heap


func _ready() -> void:
	scale.x = -1.0 if is_right else 1.0
	_cloth.frame = int(is_right)
	_heap.frame = int(is_right)
	fill()


func fold() -> void:
	_time = 0.0
	_heap.show()
	set_process(true)


func fill() -> void:
	_time = -1.0
	_cloth.set_instance_shader_parameter(&"since", 0.0)
	_cloth.show()
	_heap.hide()
	sink(0.0)
	set_process(false)


## px, with the wood under it, and the s since that is gone
func sink(by: float, falls := 0.0) -> void:
	_cloth.position.y = roundf(by)
	_heap.position.y = roundf(by)
	_heap.set_instance_shader_parameter(&"falls", smoothstep(0.0, TRAILS_IN, falls))


func _process(delta: float) -> void:
	_time += delta
	_cloth.set_instance_shader_parameter(&"since", _time)
	var lies := smoothstep(0.0, HEAPS_IN, _time)
	_heap.scale = Vector2(lerpf(0.75, 1.0, lies), lies)
	if _time > FALLS_FOR:
		_cloth.hide()
		set_process(false)
