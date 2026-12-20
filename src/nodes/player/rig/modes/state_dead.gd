extends RigMode
## Dead: a limp copy takes over where the body fell and the live figure hides until the respawn.


func _enter() -> void:
	host.spawn_limp_body()


func pose(intent: RigIntent, _input: MotionInput, _body: RigBody, _delta: float) -> void:
	intent.hidden = true
