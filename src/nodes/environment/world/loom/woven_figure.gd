class_name WovenFigure
extends Node2D
## He himself as he was at one moment, in pale thread. Its place is where he was.

const THREAD := Color(0.8, 0.735, 0.63)

var pose := RigPose.new()


func _init() -> void:
	self_modulate = THREAD
	texture_filter = TEXTURE_FILTER_NEAREST


func _draw() -> void:
	RigPainter.paint(self, pose)


func show_as(points: PackedVector2Array, yaw: float) -> void:
	for i in RigPose.COUNT:
		pose.points[i] = points[i]
	pose.yaw = yaw
	queue_redraw()


## how he stands there as seen from his own place, his old look as somebody of its size
static func take(player: Player, into: RigPose, is_mirrored := false) -> void:
	if GameOptions.rig_enabled():
		into.copy_from((player.get_node(^"Rig") as PlayerRig).view.current_pose())
		into.carry(-player.global_position)
	else:
		var speed := Vector2.ZERO if player.is_on_floor() else player.velocity
		into.copy_from(StoneSkin.pose_of(player, speed, -1.0 if player.animated_sprite_2d.flip_h else 1.0))
	if is_mirrored:
		into.yaw = -into.yaw
		into.eyes.x = -into.eyes.x
	for i in into.points.size():
		into.points[i] = (into.points[i] * Vector2(-1.0 if is_mirrored else 1.0, 1.0)).round()
