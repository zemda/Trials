class_name GorgonRay
extends Node2D

const LEFT := &"left"
const RIM := 20.0
const INTO := 14.0

@export_range(0.05, 2.0, 0.05) var lasts := 0.45

var _left := 0.0

@onready var _beams: Array[Node] = get_children()


func _ready() -> void:
	stop()


func fly(from: Vector2, to: PackedVector2Array) -> void:
	for i in mini(to.size(), _beams.size()):
		var beam := _beams[i] as Line2D
		var way := (to[i] - from).normalized()
		beam.points = PackedVector2Array([to_local(from + way * RIM), to_local(to[i] + way * INTO)])
		beam.visible = true
	_left = lasts
	set_process(true)


func stop() -> void:
	_left = 0.0
	set_process(false)
	for beam: Line2D in _beams:
		beam.visible = false


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		stop()
	for beam: Line2D in _beams:
		beam.set_instance_shader_parameter(LEFT, _left / lasts)
