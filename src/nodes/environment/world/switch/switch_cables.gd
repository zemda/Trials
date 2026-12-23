class_name SwitchCables
extends RefCounted

const TEXTURE: Texture2D = preload("res://assets/sprites/switch/cable.svg")
const OFF := Color(1, 1, 1, 0.45)

var off := OFF
## transparent takes the colour of the channel
var lit := Color.TRANSPARENT

var _host: Node2D
var _lines: Array[Line2D] = []
var _seen: int = -1


func _init(host: Node2D) -> void:
	_host = host


func refresh(on: bool, enabled: bool) -> void:
	if _seen == SwitchLink.version:
		return
	_seen = SwitchLink.version
	for line in _lines:
		line.queue_free()
	_lines.clear()
	if not enabled or not _host.is_inside_tree():
		return
	var mine := SwitchLink.channels(_host.channel)
	var world := _host.get_world_2d()
	for node in _host.get_tree().get_nodes_in_group(SwitchTarget.DRIVEN):
		if node.get_world_2d() == world and SwitchLink.shares(mine, SwitchLink.channels(node.channel)):
			_lines.append(_make(node))
	paint(on)


# with less than all of left only that share next to the driven end stays lit, like a burning fuse
func paint(on: bool, left: float = 1.0) -> void:
	var colour := off
	if on:
		colour = lit if lit.a > 0.0 else SwitchLink.accent(_host, _host.symbol, _host.channel)
	var cut := clampf(1.0 - left, 0.0, 1.0) if on else 0.0
	for line in _lines:
		line.default_color = colour
		if cut <= 0.0:
			line.gradient = null
			continue
		if line.gradient == null:
			line.gradient = Gradient.new()
			line.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		line.gradient.set_color(0, off)
		line.gradient.set_color(1, colour)
		line.gradient.set_offset(0, 0.0)
		line.gradient.set_offset(1, cut)


func _make(node: Node) -> Line2D:
	var line := Line2D.new()
	line.top_level = true
	line.global_position = Vector2.ZERO
	line.width = 2.0
	line.texture = TEXTURE
	line.texture_mode = Line2D.LINE_TEXTURE_TILE
	line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	line.points = route(_host.cable_start().round(), node.cable_anchor().round(), node.cable_keep_out() if node.has_method("cable_keep_out") else Rect2(), _host is SwitchPlate)
	_host.add_child(line)
	return line


# an L or a dogleg along the side of what it drives, never through the opening it guards
static func route(from: Vector2, to: Vector2, keep_out: Rect2, low: bool) -> PackedVector2Array:
	var side := to.x - 16.0 if from.x < to.x else to.x + 16.0
	var across := PackedVector2Array([from, Vector2(to.x, from.y), to])
	var up := PackedVector2Array([from, Vector2(from.x, to.y), to])
	var dogleg := PackedVector2Array([from, Vector2(side, from.y), Vector2(side, to.y), to])
	var routes: Array[PackedVector2Array] = [across, up, dogleg]
	if low:
		routes = [across, dogleg, up]
	for points in routes:
		if not _crosses(points, keep_out):
			return points
	return across


static func _crosses(points: PackedVector2Array, keep_out: Rect2) -> bool:
	if not keep_out.has_area():
		return false
	for i in points.size() - 1:
		var segment := Rect2(points[i], Vector2.ZERO).expand(points[i + 1]).grow(0.5)
		if keep_out.intersects(segment):
			return true
	return false
