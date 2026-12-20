extends "res://nodes/player/rig/modes/rig_mode.gd"
## Against a wall in the air: hands claw at it hand over hand, the near foot braces on it, the body faces it.

const Probe := preload("res://core/rig/terrain_probe.gd")

const REACH := 12.0
const GRAB_ABOVE := 6.0
## the figure hangs this far off the wall so its arms show reaching for it (px)
const OFF_WALL := 4.0

var _holds := PackedVector2Array([Vector2.INF, Vector2.INF])


func _enter() -> void:
	_holds[0] = Vector2.INF
	_holds[1] = Vector2.INF


func pose(intent: Intent, input: MotionInput, body: Body, _delta: float) -> void:
	intent.facing = input.wall
	intent.turned = true
	intent.shift = Vector2(-input.wall * OFF_WALL, 0.0)
	intent.feet = Intent.Feet.FREE
	intent.foot_follow = 14.0
	intent.lean = Body.PIXEL * 0.5
	var probe: Probe = host.probe
	var toward := Vector2(input.wall, 0.0)
	for i in 2:
		var shoulder := body.shoulders[i]
		var slack := 3.0 * i
		var rise := shoulder.y - _holds[i].y
		if _holds[i] == Vector2.INF or rise > GRAB_ABOVE + 3.0 + slack or rise < -2.0 - slack:
			var height := GRAB_ABOVE if input.velocity.y > 0.0 else GRAB_ABOVE + 2.0
			var from := shoulder + Vector2(0.0, -height)
			var hit := probe.cast(from, from + toward * REACH)
			_holds[i] = hit.point - toward * 1.5 if hit != null else Vector2.INF
		if _holds[i] != Vector2.INF:
			intent.hands[i] = _holds[i]
			intent.gripping[i] = 1 if body.arms.hands[i].distance_to(_holds[i]) < 1.5 else 0
		else:
			intent.hands[i] = shoulder + Vector2(3.0 * input.wall, -4.0)
	intent.hand_follow = 22.0
	var hip := body.hips[0]
	var brace := probe.cast(hip, hip + toward * REACH)
	var px := Body.PIXEL
	intent.foot_targets[0] = Vector2(minf(absf(brace.point.x - hip.x) - px, px) if brace != null else px, 2.5 * px)
	intent.foot_targets[1] = Vector2(-0.5 * px, 3.0 * px)
