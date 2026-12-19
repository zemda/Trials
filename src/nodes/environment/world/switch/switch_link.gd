class_name SwitchLink
extends RefCounted

enum Logic { ANY, ALL }

const PALETTE: Array[Color] = [
	Color("4de3ff"), Color("ff9a3c"), Color("a98bff"), Color("ffe14d"), Color("ff5fd0"), Color("9cff4d"),
]
const GLYPHS: Array[Texture2D] = [
	preload("res://assets/sprites/switch/glyph_0.svg"),
	preload("res://assets/sprites/switch/glyph_1.svg"),
	preload("res://assets/sprites/switch/glyph_2.svg"),
	preload("res://assets/sprites/switch/glyph_3.svg"),
	preload("res://assets/sprites/switch/glyph_4.svg"),
	preload("res://assets/sprites/switch/glyph_5.svg"),
]

static var version: int = 0
static var _orders: Dictionary = {}
static var _orders_version: int = -1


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


# a channel takes the symbol set on any of its switches, the rest are numbered left to right skipping taken looks
static func index(node: Node, symbol: int, channel: String) -> int:
	if symbol >= 0:
		return symbol % GLYPHS.size()
	var names := channels(channel)
	if names.is_empty() or not node.is_inside_tree():
		return 0
	if _orders_version != version:
		_orders_version = version
		_orders.clear()
	var world: World2D = node.get_world_2d()
	if not _orders.has(world):
		_orders[world] = _number(node.get_tree(), world)
	return _orders[world].get(names[0], absi(names[0].hash()) % GLYPHS.size())


static func accent(node: Node, symbol: int, channel: String) -> Color:
	return PALETTE[index(node, symbol, channel)]


static func glyph(node: Node, symbol: int, channel: String) -> Texture2D:
	return GLYPHS[index(node, symbol, channel)]


static func _number(tree: SceneTree, world: World2D) -> Dictionary:
	var left := {}
	var out := {}
	for group in ["switch_triggers", "switch_driven"]:
		for node in tree.get_nodes_in_group(group):
			var names := channels(node.channel)
			if names.is_empty() or node.get_world_2d() != world:
				continue
			if node.symbol >= 0:
				out[names[0]] = node.symbol % GLYPHS.size()
			var x: float = node.global_position.x
			if not left.has(names[0]) or x < left[names[0]]:
				left[names[0]] = x
	var keys := left.keys().filter(func(name: String) -> bool: return not out.has(name))
	keys.sort_custom(func(a: String, b: String) -> bool: return left[a] < left[b] or (left[a] == left[b] and a < b))
	var taken := out.values()
	var next := 0
	for name: String in keys:
		for i in GLYPHS.size():
			if not taken.has((next + i) % GLYPHS.size()):
				next = (next + i) % GLYPHS.size()
				break
		out[name] = next
		taken.append(next)
		if taken.size() >= GLYPHS.size():
			taken.clear()
		next = (next + 1) % GLYPHS.size()
	return out


static func take_snapshot(tree: SceneTree) -> void:
	tree.call_group("switch_triggers", "take_snapshot")
	tree.call_group("switch_driven", "take_snapshot")
