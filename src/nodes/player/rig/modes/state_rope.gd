extends RigMode
## On a rope: the figure hangs from both fists on the rope above its shoulders, the rope passing in front of it beside
## the face, the legs trailing the swing.

const TRAIL := 6.0
## where the line runs past the figure, in cells in front of its middle, clear of the face
const LINE_CELL := 6.1
const MAX_SHIFT := Vector2(20.0, 10.0)
## where each fist holds, in px up the line from its end, near fist first
const HOLD: Array[float] = [0.0, 3.5]
## the lower fist above the shoulders (px)
const FIST_ABOVE := 3.5
## extra grip slide up a back-tilted line so the fists stay close to the shoulders (px)
const TILT_SLIDE := 5.0


func pose(intent: RigIntent, input: MotionInput, _body: RigBody, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	hold_line(intent, input, input.rope_grip, input.rope_up)
	trail_legs(intent, input, TRAIL)


## Fists on the line from its end up, the figure moved so it hangs from them with the line in front of its face and
## chest.
static func hold_line(intent: RigIntent, input: MotionInput, end: Vector2, up: Vector2) -> void:
	var shoulders := input.position.y + RigBody.FLOOR.y + (RigBody.SHOULDER_CELLS[0].y + 0.5) * RigBody.PIXEL
	var shift_y := clampf(end.y + FIST_ABOVE - shoulders, -MAX_SHIFT.y, MAX_SHIFT.y)
	var head_y := input.position.y + shift_y + RigBody.FLOOR.y + (RigBody.HEAD_CELL.y + 4.0) * RigBody.PIXEL
	var at_head := end.x + up.x / maxf(-up.y, 0.3) * (end.y - head_y)
	var front := minf(at_head * intent.facing, end.x * intent.facing) * intent.facing
	var clear := LINE_CELL + (1.0 if intent.turned else 0.0)
	var middle := front - intent.facing * clear * RigBody.PIXEL
	intent.shift = Vector2(clampf(middle - input.position.x, -MAX_SHIFT.x, MAX_SHIFT.x), shift_y)
	var slide := maxf(0.0, -up.x * intent.facing * TILT_SLIDE)
	for i in 2:
		intent.hands[i] = end + up * (HOLD[i] + slide)
		intent.gripping[i] = 1


static func trail_legs(intent: RigIntent, input: MotionInput, follow: float) -> void:
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = follow
	var swing := clampf(input.velocity.x * intent.facing / 300.0, -1.0, 1.0) * RigBody.PIXEL
	intent.foot_targets[0] = Vector2(0.5 * RigBody.PIXEL - 1.5 * swing, 2.5 * RigBody.PIXEL)
	intent.foot_targets[1] = Vector2(-0.5 * RigBody.PIXEL - 1.2 * swing, 3.0 * RigBody.PIXEL)
