extends LineMode
## Hanging from the hook line: held like a rope, the legs trail the swing.

const TRAIL := 5.0


func pose(intent: RigIntent, input: MotionInput, _body: RigBody, _delta: float) -> void:
	hang(intent, input, input.hook_from, input.hook_direction(), TRAIL)
