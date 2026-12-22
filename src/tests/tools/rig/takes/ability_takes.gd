extends RefCounted

const Kit := preload("res://tests/tools/rig/takes/take_kit.gd")

const LEDGE := {"tiles": [Rect2i(4, 8, 7, 12)]}
const UPDRAFT := "res://nodes/environment/world/wind/wind_zone.tscn"

static var TAKES := {
	"dash_right": _dash(Vector2(256, 280), [Kit.tap(&"dash", 25)]),
	"dash_left": _dash(Vector2(152, 280), [Kit.tap(&"move_left", 15), Kit.tap(&"dash", 30)]),
	"dash_up": _dash(Vector2(200, 240), [Kit.hold(&"move_up", 25, 37), Kit.tap(&"dash", 25)]),
	"dash_down": _dash(Vector2(200, 264), [
		Kit.hold(&"move_up", 15, 40), Kit.hold(&"move_down", 38, 46), Kit.tap(&"dash", 40),
	]),
	"dash_diag_up": _dash(Vector2(264, 252), [
		Kit.hold(&"move_up", 25, 37), Kit.hold(&"move_right", 25, 37), Kit.tap(&"dash", 25),
	]),
	"dash_diag_down": _dash(Vector2(240, 264), [
		Kit.hold(&"move_up", 15, 40), Kit.hold(&"move_down", 38, 46), Kit.hold(&"move_right", 38, 46),
		Kit.tap(&"dash", 40),
	]),
	"glide": Kit.make(230, [
		Kit.hold(&"move_right", 10, 26), Kit.hold(&"move_up", 34, 150), Kit.hold(&"move_right", 60, 95),
		Kit.hold(&"move_left", 95, 140),
	], {"stage": LEDGE, "start": Vector2(156, 119), "abilities": "glide", "view": Vector2i(144, 128)}),
	"glide_updraft": Kit.make(230, [Kit.hold(&"move_up", 15, 160)], {
		"stage": {"props": [[UPDRAFT, Vector2(200, 256), {"size": Vector2i(6, 8), "direction": Vector2.UP,
				"strength": 2.4, "visible": false}]]},
		"abilities": "glide", "follow": "x", "view": Vector2i(96, 256), "centre": Vector2(200, 198),
	}),
	"slam": Kit.make(130, [Kit.hold(&"move_up", 20, 48), Kit.tap(&"slam", 46)],
			{"abilities": "slam", "follow": "x", "view": Kit.TALL, "centre": Kit.TALL_CENTRE}),
	"ward": Kit.make(130, [Kit.tap(&"ward", 25)], {"abilities": "ward"}),
	"recall": Kit.make(200, [Kit.hold(&"move_right", 20, 55), Kit.hold(&"move_up", 35, 55), Kit.tap(&"recall", 110)],
			{"abilities": "recall", "view": Vector2i(256, 144), "follow": "none",
			"centre": Vector2(290, 268)}),
}


static func _dash(centre: Vector2, inputs: Array) -> Dictionary:
	return Kit.make(90, inputs, {"abilities": "dash", "view": Vector2i(192, 184), "follow": "none", "centre": centre})
