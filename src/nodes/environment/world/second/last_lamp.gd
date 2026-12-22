class_name LastLamp
extends Area2D
## lights when he comes to it, its beam looks out over the sea and then goes round and round

signal lit

const COLD := Color(0.16, 0.18, 0.2)
const WARM := Color(1.5, 1.4, 1.2)
## seconds the beam looks out before it turns
const LOOK_OUT := 1.0
## radians per second, and how fast it gets there
const TURN := -0.85
const PICK_UP := 0.6

var is_lit := false
## of the beam
var power := 0.0:
	set(value):
		power = value
		_beam.modulate.a = value
		_lens.self_modulate = COLD.lerp(WARM, value)

var _turn := 0.0
var _fire: Tween

@onready var _lens: Sprite2D = $Lens
@onready var _beam: Sprite2D = $Lens/Beam
@onready var _whump: AudioStreamPlayer2D = $Whump


func _ready() -> void:
	body_entered.connect(_light.unbind(1))
	go_out()


func _process(delta: float) -> void:
	_turn = move_toward(_turn, TURN, PICK_UP * delta)
	_beam.rotation += _turn * delta


func go_out() -> void:
	is_lit = false
	if _fire != null:
		_fire.kill()
	power = 0.0
	set_process(false)


func heading() -> float:
	return _beam.global_rotation


func source() -> Vector2:
	return _lens.global_position


func _light() -> void:
	if is_lit:
		return
	is_lit = true
	lit.emit()
	_beam.rotation = 0.0
	_turn = 0.0
	_whump.play()
	_fire = create_tween()
	for step: Array in [[0.7, 0.05], [0.15, 0.09], [0.5, 0.04], [0.1, 0.16], [1.0, 0.3]]:
		_fire.tween_property(self, "power", step[0], step[1])
	_fire.tween_interval(LOOK_OUT)
	_fire.tween_callback(set_process.bind(true))
