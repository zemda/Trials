extends RefCounted
## Scripted input for the clips, in physics ticks from the start of the take.

const GROUND := {
	"start": Vector2(56, 232),
	"ticks": 420,
	"events": [
		[0, "aim", Vector2(140, 150)],
		[30, "aim", Vector2(-40, 180)],
		[60, "aim", Vector2(400, 240)],
		[70, "press", &"move_right"],
		[150, "release", &"move_right"],
		[150, "press", &"move_left"],
		[172, "release", &"move_left"],
		[172, "press", &"move_right"],
		[185, "press", &"move_up"],
		[190, "release", &"move_up"],
		[212, "press", &"move_up"],
		[245, "release", &"move_up"],
		[272, "press", &"move_up"],
		[292, "release", &"move_right"],
		[292, "press", &"move_left"],
		[305, "release", &"move_up"],
		[330, "release", &"move_left"],
		[340, "aim", Vector2(600, 180)],
		[380, "aim", Vector2(380, 300)],
	],
}

const TOOLS := {
	"start": Vector2(732, 317),
	"ticks": 340,
	"events": [
		[0, "aim", Vector2(760, 200)],
		[20, "press", &"move_up"],
		[30, "press", &"attach_rope"],
		[32, "release", &"attach_rope"],
		[34, "release", &"move_up"],
		[50, "press", &"move_right"],
		[85, "release", &"move_right"],
		[85, "press", &"move_left"],
		[120, "release", &"move_left"],
		[120, "press", &"move_right"],
		[150, "aim", Vector2(912, 100)],
		[158, "press", &"jump_off_rope"],
		[160, "release", &"jump_off_rope"],
		[172, "shoot", Vector2(912, 100)],
		[200, "release", &"grapple"],
		[226, "release", &"move_right"],
		[290, "aim", Vector2(700, 260)],
	],
}

const SWING := {
	"start": Vector2(840, 317),
	"ticks": 200,
	"events": [
		[0, "aim", Vector2(912, 100)],
		[8, "press", &"move_up"],
		[20, "shoot", Vector2(912, 100)],
		[24, "release", &"move_up"],
		[50, "press", &"move_left"],
		[64, "release", &"move_left"],
		[64, "press", &"move_right"],
		[78, "release", &"move_right"],
		[78, "press", &"move_left"],
		[92, "release", &"move_left"],
		[92, "press", &"move_right"],
		[106, "release", &"move_right"],
		[106, "press", &"move_left"],
		[120, "release", &"move_left"],
		[120, "press", &"move_right"],
		[134, "release", &"move_right"],
		[134, "press", &"move_left"],
		[148, "release", &"move_left"],
		[148, "press", &"move_right"],
		[162, "release", &"move_right"],
		[180, "release", &"grapple"],
	],
}

const ABILITIES := {
	"start": Vector2(56, 232),
	"abilities": "dash, glide, slam",
	"ticks": 330,
	"events": [
		[0, "aim", Vector2(300, 150)],
		[10, "press", &"move_right"],
		[40, "press", &"dash"],
		[41, "release", &"dash"],
		[75, "press", &"move_up"],
		[170, "release", &"move_up"],
		[170, "press", &"slam"],
		[171, "release", &"slam"],
		[230, "release", &"move_right"],
	],
}

const REPLAY := {
	"level": "res://levels/level05/Level05.tscn",
	"start": Vector2(72, -200),
	"abilities": "dash",
	"replay": true,
	"ticks": 85,
	"events": [
		[0, "press", &"move_right"],
		[16, "press", &"move_up"],
		[24, "release", &"move_up"],
		[50, "press", &"dash"],
		[52, "release", &"dash"],
		[62, "release", &"move_right"],
	],
}

const WALL := {
	"start": Vector2(500, 310),
	"ticks": 140,
	"events": [
		[0, "aim", Vector2(700, 250)],
		[5, "press", &"move_right"],
		[28, "press", &"move_up"],
		[60, "release", &"move_up"],
	],
}

const RUN := {
	"start": Vector2(300, 310),
	"ticks": 160,
	"events": [
		[0, "aim", Vector2(700, 250)],
		[5, "press", &"move_right"],
		[72, "release", &"move_right"],
		[90, "press", &"move_left"],
		[150, "release", &"move_left"],
	],
}

const WALK := {
	"start": Vector2(300, 310),
	"ticks": 120,
	"events": [
		[0, "aim", Vector2(700, 250)],
		[5, "press", &"move_right"],
		[14, "release", &"move_right"],
		[29, "press", &"move_right"],
		[38, "release", &"move_right"],
		[53, "press", &"move_right"],
		[62, "release", &"move_right"],
		[77, "press", &"move_right"],
		[86, "release", &"move_right"],
	],
}

const DEATH := {
	"start": Vector2(1000, 310),
	"ticks": 120,
	"events": [
		[0, "aim", Vector2(1100, 250)],
		[5, "press", &"move_right"],
	],
}

const LEDGE_RIGHT := {
	"start": Vector2(147, 230),
	"ticks": 90,
	"events": [
		[0, "aim", Vector2(220, 200)],
		[45, "aim", Vector2(60, 180)],
	],
}

const LEDGE_LEFT := {
	"start": Vector2(1373, 294),
	"ticks": 90,
	"events": [
		[0, "aim", Vector2(1300, 260)],
		[2, "press", &"move_left"],
		[3, "release", &"move_left"],
		[45, "aim", Vector2(1460, 250)],
	],
}

const HOVER := {
	"start": Vector2(300, 310),
	"ticks": 150,
	"events": [
		[0, "aim", Vector2(400, 250)],
		[10, "key", KEY_Z],
		[20, "press", &"move_up"],
		[24, "release", &"move_up"],
		[80, "press", &"move_right"],
		[100, "release", &"move_right"],
	],
}

const LEAP := {
	"start": Vector2(176, 310),
	"ticks": 150,
	"events": [
		[0, "aim", Vector2(700, 250)],
		[5, "press", &"move_right"],
		[40, "press", &"move_up"],
		[55, "release", &"move_up"],
		[85, "release", &"move_right"],
	],
}

const DROP_OFF := {
	"start": Vector2(932, 72),
	"ticks": 100,
	"events": [
		[0, "aim", Vector2(1040, 140)],
		[5, "press", &"move_right"],
		[20, "release", &"move_right"],
		[30, "press", &"move_left"],
		[38, "release", &"move_left"],
	],
}

const LEAP_OFF := {
	"start": Vector2(926, 72),
	"ticks": 120,
	"events": [
		[0, "aim", Vector2(1040, 60)],
		[5, "press", &"move_right"],
		[10, "press", &"move_up"],
		[14, "release", &"move_right"],
		[25, "release", &"move_up"],
	],
}

const SCRIPTED := {"drop_off": DROP_OFF, "leap_off": LEAP_OFF, "ledge_right": LEDGE_RIGHT, "ledge_left": LEDGE_LEFT, "hover": HOVER, "leap": LEAP, "wall": WALL, "run": RUN, "walk": WALK, "death": DEATH, "ground": GROUND, "tools": TOOLS, "swing": SWING, "abilities": ABILITIES, "replay": REPLAY}

const GROUPS: Array[Script] = [
	preload("res://tests/tools/rig/takes/ground_takes.gd"),
	preload("res://tests/tools/rig/takes/air_takes.gd"),
	preload("res://tests/tools/rig/takes/wall_takes.gd"),
	preload("res://tests/tools/rig/takes/line_takes.gd"),
	preload("res://tests/tools/rig/takes/ability_takes.gd"),
	preload("res://tests/tools/rig/takes/world_takes.gd"),
]


static func find(take: String) -> Dictionary:
	for group in GROUPS:
		var takes: Dictionary = group.TAKES
		if takes.has(take):
			return takes[take]
	return SCRIPTED[take]


## every movement take, group by group
static func movements() -> PackedStringArray:
	var names := PackedStringArray()
	for group in GROUPS:
		names.append_array(PackedStringArray((group.TAKES as Dictionary).keys()))
	return names
