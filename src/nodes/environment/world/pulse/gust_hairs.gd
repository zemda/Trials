class_name GustHairs
extends Node2D

const HANGS := 0.34
const STREAMS := 0.5
const FLUTTER := 0.09
const QUICK := 31.0
const LEAN := &"lean"

@export var wind: WindZone

var _tufts: Array[Sprite2D] = []
var _leans := PackedVector2Array()
var _age := 0.0


func _ready() -> void:
	for child in get_children():
		var tuft := child as Sprite2D
		if tuft != null:
			var side := tuft.global_transform.x.normalized()
			_tufts.append(tuft)
			_leans.append(Vector2(side.y * HANGS, side.dot(wind.direction.normalized()) * STREAMS))


func _process(delta: float) -> void:
	_age += delta
	var blows := absf(wind.signed_envelope(Engine.get_physics_frames()))
	for index in _tufts.size():
		var flutter := FLUTTER * blows * sin(_age * QUICK + index * 1.7)
		_tufts[index].set_instance_shader_parameter(LEAN, lerpf(_leans[index].x, _leans[index].y, blows) + flutter)
