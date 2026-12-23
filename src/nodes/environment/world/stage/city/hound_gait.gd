class_name HoundGait
extends Sprite2D
## the place alone says which leg is in front, so a replay shows the same

const FLAT := 0
const STANDS := 1
const RUNS := 2
const STRIDE := 23.0

@export var hound: LeapingHound


func _process(_delta: float) -> void:
	var at := hound.back.position
	if at.y < 0.0 or at.x == hound.leaps_at:
		frame = FLAT
	elif at.x <= 0.0:
		frame = STANDS
	else:
		frame = RUNS + int(at.x / STRIDE) % (hframes - RUNS)
