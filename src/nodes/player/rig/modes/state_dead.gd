extends "res://nodes/player/rig/modes/rig_mode.gd"
## Dead: a limp copy takes over where the body fell and the live figure hides until the respawn.


func _enter() -> void:
	host.spawn_limp_body()


func pose(intent: Intent, _input: MotionInput, _body: Body, _delta: float) -> void:
	intent.hidden = true
