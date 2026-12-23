class_name WarmBell
extends Sprite2D
## Linen over a flame. Warm air holds it open, and more of it for as long as somebody hangs in that air.

@export var slack := Vector2(0.95, 0.98)
@export var full := Vector2(1.04, 1.06)
@export var fills_in := 1.2

var _full := 0.0
var _clock := 0.0


func _process(delta: float) -> void:
	var is_lifted := GameManager.get_player().fsm.current_state.state_name == &"GLIDE"
	_full = move_toward(_full, 1.0 if is_lifted else 0.0, delta / fills_in)
	_clock += delta
	var breath := 0.007 * sin(_clock * 0.9) + 0.05 * _full * (1.0 - _full) * sin(_clock * 13.0)
	scale = slack.lerp(full, smoothstep(0.0, 1.0, _full)) + Vector2(breath, -breath)
	rotation = 0.012 * sin(_clock * 0.53)
