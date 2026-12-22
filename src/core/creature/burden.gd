class_name Burden
extends RigMass
## what a creature lets go of: it falls until it lies

const WEIGHT := 900.0
const BOUNCE := 0.18
## slower than this it stays down (px/s)
const RESTS := 60.0

var lies := false


func snap(place: Vector2) -> Vector2:
	lies = false
	return super(place)


## true in the tick it comes down on what is below
func fall(below: float, delta: float) -> bool:
	velocity.y += WEIGHT * delta
	value.y += velocity.y * delta
	if value.y < below or velocity.y <= 0.0:
		return false
	value.y = below
	velocity = Vector2(0.0, -velocity.y * BOUNCE if velocity.y > RESTS else 0.0)
	var first := not lies
	lies = true
	return first
