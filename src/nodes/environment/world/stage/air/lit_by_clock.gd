class_name LitByClock
extends Node2D
## Comes up with the time of a clock and goes out with it.

@export var clock: RoomClock
## 1/s
@export var comes_up := 6.0


func _ready() -> void:
	modulate.a = 0.0


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if clock.ticks > 0 else 0.0, comes_up * delta)
