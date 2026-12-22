class_name PulseSheet
extends Sprite2D
## a drawing on a plane, one byte a texel, that every heart of the level lights and pulls

const AGE := &"age"
const TONES := &"tones"
const STRENGTH := &"strength"
const OVER := 3.0

var _age := OVER

@onready var _skin := material as ShaderMaterial


func _ready() -> void:
	set_process(false)
	_skin.set_shader_parameter(TONES, Sheet.shrink(texture))
	if _skin.get_shader_parameter(STRENGTH) == null:
		return
	for node in get_tree().get_nodes_in_group(LevelManager.RESETS):
		if node is Heartbeat:
			(node as Heartbeat).beat.connect(_start)


func _process(delta: float) -> void:
	_age += delta
	_skin.set_shader_parameter(AGE, _age)
	set_process(_age < OVER)


func _start() -> void:
	_age = 0.0
	set_process(true)
