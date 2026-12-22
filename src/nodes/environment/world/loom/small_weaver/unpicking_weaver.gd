class_name UnpickingWeaver
extends SmallWeaver
## It wants its yarn back: unpicks the edge behind him and has to go round any hole that is wide enough.

## the edge it stands on, anything with unpick(), gap_ahead() and ends_at()
@export var edge: LoomEdge
@export_range(-1.0, 1.0, 2.0) var way := 1.0
## px/s
@export var speed := 192.0
## seconds after he has passed it
@export var after := 2.0
## px he has to be past it
@export var passed := 32.0
## px of hole it cannot cross
@export var wide := 96.0
## seconds it sits at a hole and seconds to get round it, together
@export var sits := 1.2
@export var round_time := 4.0


func _may_sleep() -> bool:
	var waiting := fsm.current_state as UnpickWait
	return fsm.current_state.state_name == &"GONE" or (waiting != null and not waiting.seen)
