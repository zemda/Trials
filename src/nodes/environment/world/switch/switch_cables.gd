class_name SwitchCables
extends RefCounted

const TEXTURE: Texture2D = preload("res://assets/sprites/switch/cable.svg")
const OFF := Color(1, 1, 1, 0.3)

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
	for node in _host.get_tree().get_nodes_in_group("switch_driven"):
		if node.get_world_2d() == world and SwitchLink.shares(mine, SwitchLink.channels(node.channel)):
			_lines.append(_make(node.cable_anchor()))
	paint(on)


func paint(on: bool) -> void:
	var colour := SwitchLink.accent(_host.symbol, _host.channel) if on else OFF
	for line in _lines:
		line.modulate = colour


func _make(target: Vector2) -> Line2D:
	var from := _host.global_position.round()
	var to := target.round()
	var line := Line2D.new()
	line.top_level = true
	line.global_position = Vector2.ZERO
	line.width = 2.0
	line.texture = TEXTURE
	line.texture_mode = Line2D.LINE_TEXTURE_TILE
	line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	line.z_index = -1
	line.points = PackedVector2Array([from, Vector2(to.x, from.y), to])
	_host.add_child(line)
	return line
