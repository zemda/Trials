extends RefCounted

const Kit := preload("res://tests/tools/rig/takes/take_kit.gd")

const WALL := {"tiles": [Rect2i(16, 3, 2, 17)]}
const SHAFT := {"tiles": [Rect2i(9, 2, 3, 18), Rect2i(16, 2, 3, 18)]}
const AT_WALL := Vector2(232, 311)

static var TAKES := {
	"wall_slide": Kit.make(130, [Kit.hold(&"move_right", 15, 100)], {
		"stage": {"tiles": [Rect2i(16, 0, 2, 20), Rect2i(9, 4, 3, 16)]}, "start": Vector2(176, 55),
		"view": Kit.TALL, "follow": "both",
	}),
	"wall_jump": Kit.make(130, [
		Kit.hold(&"move_right", 10, 50), Kit.hold(&"move_up", 18, 70), Kit.hold(&"move_left", 50, 66),
	], {"stage": WALL, "start": AT_WALL, "view": Vector2i(128, 128)}),
	"wall_drop_off": Kit.make(120, [
		Kit.hold(&"move_right", 10, 52), Kit.hold(&"move_up", 18, 40), Kit.hold(&"move_left", 52, 60),
	], {"stage": WALL, "start": AT_WALL, "view": Vector2i(128, 128)}),
	"wall_to_wall": Kit.make(170, [
		Kit.hold(&"move_up", 20, 130), Kit.hold(&"move_right", 26, 46), Kit.hold(&"move_left", 46, 68),
		Kit.hold(&"move_right", 68, 90), Kit.hold(&"move_left", 90, 112), Kit.hold(&"move_right", 112, 130),
	], {"stage": SHAFT, "start": Vector2(236, 311), "view": Vector2i(112, 160), "follow": "y",
			"centre": Vector2(224, 250)}),
}
