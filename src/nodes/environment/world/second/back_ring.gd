class_name BackRing
extends Node2D
## a ring that runs back into him and a sound, for the second X gives back

const HUSH := preload("res://assets/shaders/second/hush.gdshader")
const SPEED := 900.0
const TIME := 0.32
const LIGHT := 0.22

var _left := 0.0
var _ring := ViewQuad.new(HUSH)

@onready var _sound: AudioStreamPlayer = $Sound


func _ready() -> void:
	add_child(_ring)
	WorldLaw.of(self).felt.connect(_on_felt)
	_show()


func _process(delta: float) -> void:
	_left -= delta
	_show()


func _on_felt(flow: int) -> void:
	if flow >= 0:
		return
	_left = TIME
	_ring.shader_material().set_shader_parameter(&"ring_from", GameManager.get_player().global_position)
	_sound.play()
	_show()


func _show() -> void:
	_ring.visible = _left > 0.0
	set_process(_ring.visible)
	var paint := _ring.shader_material()
	paint.set_shader_parameter(&"ring_radius", _left * SPEED)
	paint.set_shader_parameter(&"ring_light", LIGHT * clampf(_left / TIME, 0.0, 1.0))
