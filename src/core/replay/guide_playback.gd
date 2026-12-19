class_name GuidePlayback
extends Node2D

signal finished

const LINE_COLOUR := Color(0.55, 0.8, 1.0, 0.7)
const AIM_TEXTURE := preload("res://assets/sprites/guide/aim_marker.svg")
const AIM_LEAD := 0.35
## standing still plays this many times faster, the world is frozen so waiting shows nothing
const STILL_SPEED := 4.0

var leg: GuideLeg
var time := 0.0
var _figure: GhostPlayback
var _aim: Sprite2D
var _world: WorldTrackPlayback


func play(guide_leg: GuideLeg, player: Player, level: Node = null) -> void:
	leg = guide_leg
	top_level = true
	global_position = Vector2.ZERO
	_figure = GhostPlayback.new()
	add_child(_figure)
	_figure.setup(leg.run(), player)
	_aim = Sprite2D.new()
	_aim.texture = AIM_TEXTURE
	_aim.modulate = LINE_COLOUR
	add_child(_aim)
	var track := leg.world_track()
	var host := level if level != null else get_parent()
	if track != null and host != null:
		_world = WorldTrackPlayback.new()
		_world.setup(track, host)
	_show(0.0)


func restore_world() -> void:
	if _world != null:
		_world.restore()


func _exit_tree() -> void:
	restore_world()


func figure() -> Node2D:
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
	if _world != null:
		_apply_world(at)
	var shot := leg.shot_at(at, AIM_LEAD)
	_aim.visible = shot >= 0
	if shot >= 0:
		_aim.global_position = leg.shot_targets[shot]
	queue_redraw()


func _apply_world(at: float) -> void:
	var run := leg.run()
	var n := run.sample_count()
	if n == 0:
		return
	var hi := clampi(run.times.bsearch(at), 0, n - 1)
	var lo := maxi(hi - 1, 0)
	var frac := 0.0
	if hi != lo:
		var span := run.times[hi] - run.times[lo]
		if span > 0.0 and span <= GhostPlayback.MAX_LERP_GAP:
			frac = clampf((at - run.times[lo]) / span, 0.0, 1.0)
	_world.apply(lo, hi, frac)


func _draw() -> void:
	if leg == null:
		return
	var line := leg.line_at(time)
	if line.size() >= 2:
		draw_polyline(line, LINE_COLOUR, 1.0)
