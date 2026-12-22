extends RefCounted

const Kit := preload("res://tests/tools/rig/takes/take_kit.gd")

const ROPE := "res://nodes/environment/world/rope/Rope.tscn"
const POINT := "res://nodes/environment/world/hook_point/HookPoint.tscn"
const CRATE := "res://nodes/environment/world/hook_crate/HookCrate.tscn"
const ANCHOR := Vector2(276, 160)
const ROPED := {"props": [[ROPE, Vector2(212, 176), {"segment_count": 10}]]}
const HOOKED := {"props": [[POINT, Vector2(264, 160), {"is_one_time_use": false, "one_time_use_chance": 0.0, "x_scale": 2}]]}
const PITCH := Vector2(24, -6)

static var TAKES := {
	"rope_grab": _rope(110, []),
	"rope_climb": _rope(180, [
		Kit.hold(&"climb_rope_up", 50, 82), Kit.hold(&"climb_rope_down", 110, 142),
	]),
	"rope_swing": _rope(220, [
		Kit.hold(&"move_right", 45, 75), Kit.hold(&"move_left", 75, 108), Kit.hold(&"move_right", 108, 140),
		Kit.hold(&"move_left", 140, 170),
	]),
	"rope_jump": _rope(170, [
		Kit.hold(&"move_right", 45, 75), Kit.hold(&"move_left", 75, 108), Kit.hold(&"move_right", 108, 140),
		Kit.tap(&"jump_off_rope", 122),
	]),
	"rope_let_go": _rope(120, [Kit.tap(&"jump_off_rope", 70)]),
	"hook_throw": _hook(180, [Kit.shoot(25, ANCHOR, 100)]),
	"hook_miss": _hook(110, [Kit.shoot(25, Vector2(330, 290), 60)]),
	"hook_swing": _hook(270, [
		Kit.hold(&"move_up", 20, 44), Kit.shoot(34, ANCHOR, 200), Kit.hold(&"move_right", 70, 100),
		Kit.hold(&"move_left", 100, 134), Kit.hold(&"move_right", 134, 166),
	]),
	"hook_release": _hook(170, [
		Kit.hold(&"move_up", 20, 44), Kit.shoot(34, ANCHOR, 94), Kit.hold(&"move_right", 60, 92),
	]),
	"crate_pull": Kit.make(150, [Kit.shoot(20, Vector2(290, 304), 90)],
			{"stage": {"props": [[CRATE, Vector2(290, 304)]]}, "view": Kit.WIDE, "follow": "none",
			"centre": Vector2(245, 290)}),
}


static func _rope(ticks: int, inputs: Array) -> Dictionary:
	var grab: Array = [Kit.hold(&"move_up", 12, 26), Kit.tap(&"attach_rope", 22)]
	return Kit.make(ticks, grab + inputs, {"stage": ROPED, "gaze": PITCH, "view": Vector2i(176, 208),
			"follow": "none", "centre": Vector2(212, 228)})


static func _hook(ticks: int, inputs: Array) -> Dictionary:
	return Kit.make(ticks, inputs, {"stage": HOOKED, "view": Vector2i(256, 280), "follow": "none",
			"centre": Vector2(272, 188)})
