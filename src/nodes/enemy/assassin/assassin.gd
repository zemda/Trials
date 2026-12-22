class_name Assasin
extends Enemy

@export var should_wander: bool = true
## Seconds between getting close and the blast. Levels use the instant blast (0) as a boost.
@export_range(0.0, 3.0) var fuse_time: float = 0.0
## Only a player within this many pixels of the Assassin at detonation is thrown
@export_range(1.0, 400.0) var blast_radius: float = 64.0

@onready var explo_sound: AudioStreamPlayer2D = $AudioStreamPlayer2D


func state_name() -> StringName:
	return fsm.current_state.state_name if fsm.current_state != null else &""


## it is still there for a moment after that
func has_burst() -> bool:
	return fsm.current_state is AssassinExplode and (fsm.current_state as AssassinExplode).detonated
