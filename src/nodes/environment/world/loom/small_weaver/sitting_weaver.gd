class_name SittingWeaver
extends SmallWeaver
## Sits where the shuttle runs and ducks before it comes, to be seen with the sound off.

@export var shuttle: Shuttle


func _ready() -> void:
	super()
	shuttle.warned.connect(_on_warned)


func _may_sleep() -> bool:
	return true


func _on_warned(_from_far: bool) -> void:
	duck(shuttle.warn + absf(shuttle.reach) / shuttle.speed)
