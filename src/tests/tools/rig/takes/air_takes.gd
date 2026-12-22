extends RefCounted

const Kit := preload("res://tests/tools/rig/takes/take_kit.gd")

const SPRING := "res://nodes/environment/world/spring/Spring.tscn"
const LOW_LEDGE := {"tiles": [Rect2i(8, 17, 5, 3)]}
const HIGH_LEDGE := {"tiles": [Rect2i(8, 7, 5, 13)]}
const TOWER := Vector2(180, 103)

static var TAKES := {
	"hop": Kit.make(140, [Kit.hold(&"move_up", 20, 23), Kit.hold(&"move_up", 84, 87)], _tall()),
	"jump_stand": Kit.make(110, [Kit.hold(&"move_up", 20, 50)], _tall()),
	"jump_run": Kit.make(130, [Kit.hold(&"move_right", 8, 90), Kit.hold(&"move_up", 35, 62)],
			{"follow": "x", "view": Kit.TALL, "centre": Kit.TALL_CENTRE}),
	"land_soft": Kit.make(120, [Kit.hold(&"move_right", 15, 29)],
			{"stage": LOW_LEDGE, "start": Vector2(196, 263), "view": Kit.TALL}),
	"fall_long": Kit.make(160, [Kit.hold(&"move_right", 15, 27)],
			{"stage": HIGH_LEDGE, "start": TOWER, "view": Kit.TALL}),
	"land_hard": Kit.make(150, [Kit.hold(&"move_right", 10, 24)],
			{"stage": HIGH_LEDGE, "start": TOWER, "view": Kit.TALL}),
	"land_run": Kit.make(140, [Kit.hold(&"move_right", 10, 105)],
			{"stage": HIGH_LEDGE, "start": TOWER, "view": Kit.TALL}),
	"spring": Kit.make(130, [Kit.hold(&"move_right", 15, 32)],
			{"stage": {"props": [[SPRING, Vector2(232, 316)]]}, "view": Kit.TALL}),
}


static func _tall() -> Dictionary:
	return {"follow": "x", "view": Kit.TALL, "centre": Kit.TALL_CENTRE}
