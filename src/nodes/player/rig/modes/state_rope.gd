extends LineMode
## On a rope: the figure hangs from both fists on the rope above its shoulders, the rope passing in front of it beside
## the face, the legs trailing the swing.

const TRAIL := 6.0


func pose(intent: RigIntent, input: MotionInput, _body: RigBody, _delta: float) -> void:
	hang(intent, input, input.rope_grip, input.rope_up, TRAIL)
