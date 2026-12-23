extends RigMode


func _enter() -> void:
	host.spawn_limp_body()


func pose(intent: RigIntent, _input: MotionInput, _body: RigBody, _delta: float) -> void:
	intent.hidden = true
