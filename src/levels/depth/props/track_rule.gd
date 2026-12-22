class_name TrackRule
extends PropRule
## Every moving platform runs along something: the piece is a line that takes the points of its way.


func place(context: DepthContext, into: PropLayer) -> void:
	for platform: MovingPlatform in context.level.find_children("*", "MovingPlatform", true, false):
		if not await into.pacer.pace():
			return
		var middle := Vector2(platform.platform_length, 1.0) * 0.5 * SolidGrid.TILE
		into.spawn(scene, platform.global_position + middle).set("points", platform.curve.tessellate())
