extends TrapState

@onready var shuttle: Shuttle = owner


func _enter() -> void:
	var came := shuttle.travelled > 0.0
	shuttle.from_far = shuttle.from_far != came
	shuttle.peek = 0.0 if came else Shuttle.RESTS * Shuttle.TILE
	shuttle.travelled = 0.0


## it runs on to the back of the box
func update(delta: float) -> void:
	shuttle.peek = move_toward(shuttle.peek, Shuttle.RESTS * Shuttle.TILE, shuttle.speed * Shuttle.TILE * delta)
	if shuttle.peek == Shuttle.RESTS * Shuttle.TILE:
		shuttle.set_physics_process(false)
