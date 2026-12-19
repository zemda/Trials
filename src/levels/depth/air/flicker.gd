class_name Flicker
extends CanvasItem

@export_range(0.0, 1.0) var base_alpha := 0.5
@export_range(0.0, 1.0) var amount := 0.1
@export var speed := 1.0

var _clock := 0.0
var _phase := 0.0


func _ready() -> void:
	_phase = float(hash(get_path()) % 1000) * 0.01


func _process(delta: float) -> void:
	_clock += delta * speed
	var wave := sin(_clock * 1.7 + _phase) * 0.6 + sin(_clock * 4.3 + _phase * 2.0) * 0.4
	modulate.a = clampf(base_alpha + wave * amount, 0.0, 1.0)
