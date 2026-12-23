class_name GuidePlayback
extends Node2D

signal finished

const GROUP := &"guide_playback"
## members get follow_guide(figure) when a guide starts
const WATCHERS := &"guide_watchers"
const AIM_COLOUR := Color(0.55, 0.8, 1.0, 0.7)
const AIM_TEXTURE := preload("res://assets/sprites/guide/aim_marker.svg")
const AIM_LEAD := 0.35
## the rest of a longer wait is skipped, this much shows the rhythm before he goes
const WAIT_SHOWN := 3.0
const OVER_ALL := 100

var leg: GuideLeg
var time := 0.0
var _figure: GhostPlayback
var _aim: Sprite2D


func play(guide_leg: GuideLeg, player: Player, level: Node = null) -> void:
	leg = guide_leg
	add_to_group(GROUP)
	top_level = true
	global_position = Vector2.ZERO
	# over the near layers and the looms, it is there to be seen
	z_index = OVER_ALL
	_figure = GhostPlayback.new()
	add_child(_figure)
	_figure.setup(GhostTape.new([leg.recording]), player, level if level != null else get_parent())
	_figure.draw_at(OVER_ALL)
	_aim = Sprite2D.new()
	_aim.texture = AIM_TEXTURE
	_aim.modulate = AIM_COLOUR
	add_child(_aim)
	_show(0.0)
	get_tree().call_group(WATCHERS, &"follow_guide", _figure)


func figure() -> GhostPlayback:
	return _figure


func _process(delta: float) -> void:
	if leg == null:
		return
	time = minf(maxf(time + delta, leg.moves_again_at(time) - WAIT_SHOWN), leg.duration())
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
