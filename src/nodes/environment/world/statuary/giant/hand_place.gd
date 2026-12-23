class_name HandPlace
extends Marker2D
## Where a hand of the giant waits, its position is the middle of the open palm. It serves the first place on whose ground he is,
## one where it grabs once he has set foot there.

## where he is while the hand serves this place, from this marker
@export var ground := Rect2(-400.0, -800.0, 800.0, 1000.0)
## px it goes up with him, with a full fist, and down to fetch him
@export var rise := 160.0
@export var rise_fed := 160.0
@export var drop := 0.0
## px under it where it hangs until he has looked away once
@export var hangs := 0.0
## off: the fingers stay at his knees
@export var shuts := true
## he stands on something else here, it comes for him with what it has eaten thrown away
@export var grabs := false


func serves(point: Vector2) -> bool:
	return ground.has_point(to_local(point))
