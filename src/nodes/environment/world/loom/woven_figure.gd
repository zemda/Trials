class_name WovenFigure
extends Node2D
## He himself as he was at one moment, in white thread. Its place is where he was.

const LIMBS: Array[Vector2i] = [
	Vector2i(RigPose.HIPS, RigPose.CHEST), Vector2i(RigPose.CHEST, RigPose.HEAD),
	Vector2i(RigPose.CHEST, RigPose.ELBOW_L), Vector2i(RigPose.ELBOW_L, RigPose.HAND_L),
	Vector2i(RigPose.CHEST, RigPose.ELBOW_R), Vector2i(RigPose.ELBOW_R, RigPose.HAND_R),
	Vector2i(RigPose.HIPS, RigPose.KNEE_L), Vector2i(RigPose.KNEE_L, RigPose.FOOT_L),
	Vector2i(RigPose.HIPS, RigPose.KNEE_R), Vector2i(RigPose.KNEE_R, RigPose.FOOT_R)]

@export var thread := Color(0.97, 0.95, 0.9)

var points := PackedVector2Array():
	set(value):
		points = value
		queue_redraw()


func _draw() -> void:
	sew(self, points, thread)


## his points as seen from where he stands, his old look as somebody of its size
static func taken(player: Player) -> PackedVector2Array:
	var pose: RigPose
	if GameOptions.rig_enabled():
		pose = RigPose.new()
		pose.copy_from((player.get_node(^"Rig") as PlayerRig).view.current_pose())
		pose.carry(-player.global_position)
	else:
		var speed := Vector2.ZERO if player.is_on_floor() else player.velocity
		pose = StoneSkin.pose_of(player, speed, -1.0 if player.animated_sprite_2d.flip_h else 1.0)
	for i in pose.points.size():
		pose.points[i] = pose.points[i].round()
	return pose.points


static func sew(on: CanvasItem, joints: PackedVector2Array, color: Color) -> void:
	if joints.is_empty():
		return
	for limb in LIMBS:
		on.draw_line(joints[limb.x], joints[limb.y], color, 3.0 if limb.y == RigPose.CHEST else 2.0)
	on.draw_circle(joints[RigPose.HEAD] - Vector2(0.0, 4.0), 4.0, color, false, 2.0)
