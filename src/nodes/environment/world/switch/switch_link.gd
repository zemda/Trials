class_name SwitchLink
extends RefCounted

enum Logic { ANY, ALL }

const PALETTE: Array[Color] = [
	Color("4de3ff"), Color("ff9a3c"), Color("ff5fd0"), Color("9cff4d"), Color("ffe14d"), Color("9f7dff"),
]
const GLYPHS: Array[Texture2D] = [
	preload("res://assets/sprites/switch/glyph_0.svg"),
	preload("res://assets/sprites/switch/glyph_1.svg"),
	preload("res://assets/sprites/switch/glyph_2.svg"),
	preload("res://assets/sprites/switch/glyph_3.svg"),
]

static var version: int = 0


static func bump() -> void:
	version += 1


static func channels(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for part in text.split(","):
		var name := part.strip_edges()
		if name != "":
			out.append(name)
	return out


static func shares(a: PackedStringArray, b: PackedStringArray) -> bool:
	for name in a:
		if b.has(name):
			return true
	return false


static func find_sources(node: Node, text: String) -> Array:
	var out: Array = []
	var wanted := channels(text)
	if wanted.is_empty() or not node.is_inside_tree():
		return out
	var world: World2D = node.get_world_2d()
	for trigger in node.get_tree().get_nodes_in_group("switch_triggers"):
		if trigger.get_world_2d() == world and shares(wanted, channels(trigger.channel)):
			out.append(trigger)
	return out


static func evaluate(sources: Array, all: bool, invert: bool, use_snapshot: bool) -> bool:
	var on := false
	if not sources.is_empty():
		on = all
		for source in sources:
			var value: bool = source.snapshot_on() if use_snapshot else source.is_on()
			if all:
				on = on and value
			else:
				on = on or value
	return on != invert


static func accent(symbol: int, channel: String) -> Color:
	var index := symbol if symbol >= 0 else absi(channel.hash())
	return PALETTE[index % PALETTE.size()]


static func glyph(symbol: int, channel: String) -> Texture2D:
	var index := symbol if symbol >= 0 else absi(channel.hash())
	return GLYPHS[floori(float(index) / PALETTE.size()) % GLYPHS.size()]


static func take_snapshot(tree: SceneTree) -> void:
	tree.call_group("switch_triggers", "take_snapshot")
	tree.call_group("switch_driven", "take_snapshot")
