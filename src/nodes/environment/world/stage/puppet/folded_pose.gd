class_name FoldedPose
extends RefCounted
## Knees that give way: hips, chest and chin come down on the feet one after the other.

## px the hips can go down before they sit, and the chest before the head rests on it
const HIPS := 5.0
const CHEST := 8.0


static func bend(pose: RigPose, down: float) -> void:
	var points := pose.points
	var sits := Vector2(0.0, minf(down, HIPS))
	var slumps := Vector2(0.0, minf(down, CHEST))
	points[RigPose.HIPS] += sits
	points[RigPose.CHEST] += slumps
	points[RigPose.HEAD] += Vector2(0.0, down)
	for side in 2:
		var out := 1.0 if side == 1 else -1.0
		points[RigPose.HIP_L + side] += sits
		points[RigPose.SHOULDER_L + side] += slumps
		var hand := points[RigPose.HAND_L + side] + slumps
		points[RigPose.HAND_L + side] = Vector2(hand.x + out * down * 0.2, minf(hand.y, points[RigPose.ROOT].y))
		_bow(points, RigPose.SHOULDER_L + side, RigPose.ELBOW_L + side, RigPose.HAND_L + side, ArmPair.LENGTH, -out)
		_bow(points, RigPose.HIP_L + side, RigPose.KNEE_L + side, RigPose.FOOT_L + side, LegPair.LENGTH, -out)


static func _bow(points: PackedVector2Array, root: int, joint: int, tip: int, length: float, sway: float) -> void:
	points[joint] = TwoBone.bow(points[root], points[tip], length, sway)
