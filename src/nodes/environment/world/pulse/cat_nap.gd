class_name CatNap
extends Sprite2D
## asleep, until a heart of the level beats: then it lifts its head for a moment

const BREATH := 1.1
const NOTICES := 0.12
const LOOKS := 1.3
const AWAKE := 2
const LONG_AGO := 9.0
## the pull of tied_heart.gdshader
const WAVE := 2600.0
const DRAWN := 0.07

## the drawing it lies on, a beat pulls it and the cat with it
@export var bed: PulseSheet

var _clock := 0.0
var _age := LONG_AGO
var _pull := Vector2.ZERO
var _late := 0.0

@onready var _lies := position


func _ready() -> void:
	var skin := bed.material as ShaderMaterial
	var arm := position - bed.position - (skin.get_shader_parameter(&"core") as Vector2)
	var part := arm.length() / float(skin.get_shader_parameter(&"reach"))
	_pull = (0.6 * arm.orthogonal() - arm) * float(skin.get_shader_parameter(&"squeeze")) * exp(-part * part)
	_late = arm.length() / WAVE
	for node in get_tree().get_nodes_in_group(LevelManager.RESETS):
		if node is Heartbeat:
			(node as Heartbeat).beat.connect(func() -> void: _age = 0.0)


func _process(delta: float) -> void:
	_clock += delta
	_age += delta
	frame = AWAKE if _age > NOTICES and _age < LOOKS else int(_clock / BREATH) % AWAKE
	var late := maxf(_age - _late, 0.0)
	var after := maxf(late - DRAWN, 0.0)
	position = _lies + _pull * smoothstep(0.0, DRAWN, late) * exp(-5.5 * after) * cos(9.0 * after)
