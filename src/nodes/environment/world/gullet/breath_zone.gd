class_name BreathZone
extends BeatWind
## one beat blows along direction, the next sucks back

## the way the next beat will move the air, 1 along direction, -1 back
signal turned(next: float)

## strength of the way back, strength is the way out
@export var back_strength := 2.0
## where tufts of hair stand, px from the middle
@export var hairs := PackedVector2Array()

var next := 1.0

var _now := 0.0


func _ready() -> void:
	super()
	if not hairs.is_empty():
		add_child(BreathHairs.new(self))


func reset() -> void:
	super()
	next = 1.0
	turned.emit(next)


func signed_envelope(frame: int) -> float:
	var level := super(frame)
	return level if _now > 0.0 else -level * back_strength / strength


func look_at_time(t: float) -> Vector2:
	var level := signed_envelope(floori(t))
	return Vector2(level, 1.0) if level != 0.0 else Vector2.ZERO


func _on_beat() -> void:
	super()
	_now = next
	next = -next
	turned.emit(next)
