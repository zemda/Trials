class_name GiantHead
extends Sprite2D
## His face follows the palm. The pictures go from looking down at the street to looking straight at whoever stands on his hand.

## degrees he looks down in the first and in the last picture
@export var looks := Vector2(50.0, 2.0)
## Hz
@export var slowness := 0.35
## where his eyes are from the joint of the neck
@export var brow := Vector2(-60.0, -70.0)

var _pitch := RigSpring.new()


func follow(palm: GiantPalm, delta: float) -> void:
	_pitch.frequency = slowness
	_pitch.damping = 0.9
	_show(_pitch.step(_wanted(palm), delta))


func settle(palm: GiantPalm) -> void:
	_pitch.snap(_wanted(palm))
	_show(_pitch.value)


func _wanted(palm: GiantPalm) -> float:
	var to := palm.position + Vector2(palm.size.x * 0.5, -20.0) - position - brow
	return clampf(rad_to_deg(atan2(to.y, absf(to.x))), minf(looks.x, looks.y), maxf(looks.x, looks.y))


func _show(pitch: float) -> void:
	frame = clampi(roundi(remap(pitch, looks.x, looks.y, 0.0, hframes * vframes - 1.0)), 0, hframes * vframes - 1)
