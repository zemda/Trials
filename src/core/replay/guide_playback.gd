class_name GuidePlayback
extends Node2D

signal finished

const GROUP := &"guide_playback"
const LINE_COLOUR := Color(0.55, 0.8, 1.0, 0.7)
const AIM_TEXTURE := preload("res://assets/sprites/guide/aim_marker.svg")
const AIM_LEAD := 0.35
## standing still plays this many times faster, the world is frozen so waiting shows nothing
const STILL_SPEED := 4.0

var leg: GuideLeg
var time := 0.0
var _figure: GhostPlayback
var _aim: Sprite2D


func play(guide_leg: GuideLeg, player: Player, level: Node = null) -> void:
	leg = guide_leg
	add_to_group(GROUP)
	top_level = true
	global_position = Vector2.ZERO
	_figure = GhostPlayback.new()
	add_child(_figure)
	_figure.setup(GhostTape.new([leg.recording]), player, level if level != null else get_parent())
	_aim = Sprite2D.new()
	_aim.texture = AIM_TEXTURE
	_aim.modulate = LINE_COLOUR
	add_child(_aim)
	_show(0.0)


func figure() -> GhostPlayback:
	return _figure


func _process(delta: float) -> void:
	if leg == null:
		return
	time = minf(time + delta * (STILL_SPEED if leg.is_still_at(time) else 1.0), leg.duration())
	_show(time)
	if time >= leg.duration():
		set_process(false)
		finished.emit()


func _show(at: float) -> void:
	_figure.set_manual_time(at)
	var shot := leg.shot_at(at, AIM_LEAD)
	_aim.visible = shot >= 0
	if shot >= 0:
		_aim.global_position = leg.shot_targets[shot]
	queue_redraw()


func _draw() -> void:
	if leg == null:
		return
	var line := leg.line_at(time)
	if line.size() >= 2:
		draw_polyline(line, LINE_COLOUR, 1.0)
