extends RefCounted

const Kit := preload("res://tests/tools/rig/takes/take_kit.gd")

const WIND := "res://nodes/environment/world/wind/wind_zone.tscn"
const PLATFORM := "res://nodes/environment/world/moving_platform/MovingPlatform.tscn"
const TELEPORT := "res://levels/teleport_area/TeleportArea.tscn"
const SPIKES := "res://nodes/environment/traps/spikes.tscn"
const GUST := {"props": [[WIND, Vector2(240, 280), {"size": Vector2i(64, 8), "strength": 1.4, "visible": false}]]}

static var TAKES := {
	"wind_idle": Kit.make(140, [], {"stage": {"props": [[WIND, Vector2(240, 280),
			{"size": Vector2i(64, 8), "strength": 1.4, "push_idle": true, "visible": false}]]}}),
	"wind_back": Kit.make(130, [Kit.hold(&"move_right", 15, 90)], {"stage": GUST}),
	"wind_front": Kit.make(130, [Kit.hold(&"move_left", 15, 100)],
			{"stage": GUST, "gaze": Vector2(-60, -12)}),
	"ride_sideways": _ride([Vector2.ZERO, Vector2(32, 0), Vector2.ZERO]),
	"ride_lift": _ride([Vector2.ZERO, Vector2(0, -64), Vector2.ZERO]),
	"teleport": Kit.make(150, [Kit.hold(&"move_right", 15, 45)], {
		"stage": {"props": [[TELEPORT, Vector2(256, 300), {"correct_chance": 1.0,
				"children": {"HappyPath": Vector2(96, 11)}}]]},
		"view": Vector2i(224, 96), "follow": "none", "centre": Vector2(290, 290),
	}),
	"death": Kit.make(160, [Kit.hold(&"move_right", 15, 60)], {
		"stage": {"props": [[SPIKES, Vector2(264, 312)]]},
		"view": Vector2i(176, 96), "follow": "none", "centre": Vector2(230, 290),
	}),
	"fly_mode": Kit.make(150, [
		[[10, "key", KEY_Z]], Kit.hold(&"move_up", 25, 40), Kit.hold(&"move_right", 55, 75),
		Kit.hold(&"move_left", 90, 110), [[125, "key", KEY_Z]],
	], {"follow": "none", "view": Vector2i(224, 128), "centre": Vector2(216, 270)}),
}


static func _ride(points: Array) -> Dictionary:
	var curve := Curve2D.new()
	for point: Vector2 in points:
		curve.add_point(point)
	return Kit.make(180, [], {
		"stage": {"props": [[PLATFORM, Vector2(184, 288),
				{"curve": curve, "loop": true, "loop_speed": 0.2, "platform_length": 5}]]},
		"start": Vector2(224, 278), "view": Vector2i(176, 144), "follow": "none", "centre": Vector2(240, 248),
	})
