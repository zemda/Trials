class_name BreathTufts
extends Node2D
## painted tufts on the walls of a breath, they lean the way the next one will go; what hangs here swings in it

const LEANS := 0.5
const SWING_TIME := 0.35
const FLUTTER := 0.12
const QUICK := 27.0
const LEAN := &"lean"
const SWAY := 0.34
const PULL := 26.0
const DRAG := 1.6
const STILL := 0.004

@export var breath: BreathZone

var _tufts: Array[Sprite2D] = []
var _sides := PackedFloat32Array()
var _hung: Array[Node2D] = []
var _lean := 1.0
var _age := 0.0
var _sway := 0.0
var _speed := 0.0


func _ready() -> void:
	for child: Node2D in get_children():
		if child is Sprite2D:
			_tufts.append(child)
			_sides.append(signf(child.global_transform.x.dot(breath.direction)))
		else:
			_hung.append(child)
	breath.turned.connect(set_process.bind(true).unbind(1))


func _process(delta: float) -> void:
	_age += delta
	_lean = move_toward(_lean, breath.next, delta * 2.0 / SWING_TIME)
	var blows := breath.signed_envelope(Engine.get_physics_frames())
	for index in _tufts.size():
		var flutter := FLUTTER * absf(blows) * sin(_age * QUICK + index * 1.7)
		_tufts[index].set_instance_shader_parameter(LEAN, _sides[index] * (sin(_lean * PI * 0.5) * LEANS + flutter))
	_swing(blows, delta)
	if blows == 0.0 and _lean == breath.next and absf(_sway) + absf(_speed) < STILL:
		set_process(false)


func _swing(blows: float, delta: float) -> void:
	if _hung.is_empty():
		return
	_speed += (PULL * (-blows * breath.direction.x * SWAY - _sway) - DRAG * _speed) * delta
	_sway += _speed * delta
	for thing in _hung:
		thing.rotation = _sway
