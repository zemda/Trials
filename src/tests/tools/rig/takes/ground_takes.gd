extends RefCounted

const Kit := preload("res://tests/tools/rig/takes/take_kit.gd")

const WIND := "res://nodes/environment/world/wind/wind_zone.tscn"
const HEADWIND := {"props": [[WIND, Vector2(240, 280),
		{"size": Vector2i(48, 8), "direction": Vector2.LEFT, "strength": 6.0, "visible": false}]]}
const WALL := {"tiles": [Rect2i(16, 12, 2, 8)]}
const CRATE := "res://nodes/environment/world/hook_crate/HookCrate.tscn"

static var TAKES := {
	"idle": Kit.make(240, []),
	"idle_look": Kit.make(240, [
		Kit.gaze(20, Vector2(20, -70)), Kit.gaze(75, Vector2(60, 30)),
		Kit.gaze(130, Vector2(-70, -12)), Kit.gaze(185, Vector2(60, -12)),
	]),
	"walk": Kit.make(170, [Kit.hold(&"move_right", 15, 130)], {"stage": HEADWIND}),
	"run_start": Kit.make(100, [Kit.hold(&"move_right", 20, 60)]),
	"run_full": Kit.make(150, [Kit.hold(&"move_right", 10, 120)]),
	"run_stop": Kit.make(110, [Kit.hold(&"move_right", 6, 48)]),
	"run_turn": Kit.make(130, [Kit.hold(&"move_right", 8, 50), Kit.hold(&"move_left", 50, 92)]),
	"steps": Kit.make(120, [
		Kit.hold(&"move_right", 15, 23), Kit.hold(&"move_right", 48, 54), Kit.hold(&"move_left", 80, 86),
	]),
	"push_wall": Kit.make(130, [Kit.hold(&"move_right", 15, 100)], {"stage": WALL, "start": Vector2(226, 311)}),
	"push_crate": Kit.make(150, [Kit.hold(&"move_right", 15, 105)],
			{"stage": {"props": [[CRATE, Vector2(232, 304)]]}}),
	"ledge_stance": Kit.make(150, [Kit.tap(&"move_right", 20), Kit.gaze(70, Vector2(-60, -12))],
			{"stage": {"tiles": [Rect2i(6, 16, 7, 4)]}, "start": Vector2(205, 247)}),
	"knockback": Kit.make(130, [[[30, "knockback", Vector2(-1.0, -0.6).normalized(), 150.0]]]),
}
