class_name LandingMark
extends Node2D
## each time the world stops, it shows where a full jump will take its piece
## an arrow goes there from its leading edge, and an outline waits there if the piece itself is not in the way

## the outline of what carries, the edge that comes at you, or the diamond of a thing that only kills
enum Shape { BOX, FRONT, DIAMOND }

const PATH_DASH := 2.0
const DASH := 4.0
const HEAD := 5.0

@export var color := Color(0.886, 0.933, 0.886, 0.78)
@export var path_color := Color(0.886, 0.933, 0.886, 0.45)
@export var shape := Shape.BOX
## as many jumps ahead it looks for what has not set out yet
@export_range(1, 4) var foresight := 1

var _piece: WreckPiece
var _half := Vector2.ZERO
var _dashes := PackedVector2Array()
var _step := Vector2.ZERO
var _jump_ticks := 0
var _shown_for := -1


func _ready() -> void:
	_piece = get_parent()
	top_level = true
	# nothing inside the walls needs one
	z_index = -1
	hide()
	add_to_group(LevelManager.RESETS)
	_jump_ticks = ceili(GameManager.get_player().movement_data.full_jump_time() * Engine.physics_ticks_per_second)
	WorldLaw.of(self).flow_changed.connect(_on_flow_changed)
	reset()


## after the clocks, they go back in the same moment
func reset() -> void:
	_place.call_deferred()


func fit(extent: Vector2) -> void:
	_half = extent / 2.0
	var half := _half - Vector2.ONE / 2.0
	match shape:
		Shape.BOX:
			_dash_along([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y), -half])
		Shape.FRONT:
			_dash_along([Vector2(0.0, -half.y), Vector2(0.0, half.y)])
		Shape.DIAMOND:
			var arm := half * 0.6
			_dash_along([Vector2(0.0, -arm.y), Vector2(arm.x, 0.0), Vector2(0.0, arm.y), Vector2(-arm.x, 0.0), Vector2(0.0, -arm.y)])


func _dash_along(corners: PackedVector2Array) -> void:
	for i in corners.size() - 1:
		var side := corners[i + 1] - corners[i]
		var dashes := maxi(roundi((side.length() / DASH + 1.0) / 2.0), 1) * 2 - 1
		for dash in range(0, dashes, 2):
			_dashes.append(corners[i] + side * dash / dashes)
			_dashes.append(corners[i] + side * (dash + 1) / dashes)


func _on_flow_changed(flow: int) -> void:
	if flow == 0:
		_place()


func _place() -> void:
	if _piece.clock == null or _piece.clock.ticks == _shown_for:
		return
	var now := _piece.clock.ticks
	var then := now
	for jumps in range(1, foresight + 1):
		then = _piece.clock.after_jump(_jump_ticks * jumps)
		if _piece.is_out(then):
			break
	var step := _piece.position_at(then) - _piece.position_at(now)
	_shown_for = now
	visible = _piece.counts_at(then) and (step != Vector2.ZERO or not _piece.counts_at(now))
	global_transform = Transform2D(_piece.angle_at(then), _piece.global_position + step)
	reset_physics_interpolation()
	_step = step.rotated(-global_rotation)
	queue_redraw()


func _draw() -> void:
	if shape == Shape.BOX and _step != Vector2.ZERO and absf(_step.x) < 2.0 * _half.x and absf(_step.y) < 2.0 * _half.y:
		_draw_arrow()
		return
	draw_dashed_line(-_step, Vector2.ZERO, path_color, 1.0, PATH_DASH, true)
	draw_multiline(_dashes, color, 1.0)


func _draw_arrow() -> void:
	var way := _step.normalized()
	# as far as the middle of the piece is from its edge in that direction
	var tip := way * minf(_half.x / maxf(absf(way.x), 0.001), _half.y / maxf(absf(way.y), 0.001))
	draw_dashed_line(tip - _step, tip, color, 1.0, PATH_DASH, true)
	draw_polyline([tip - way.rotated(0.7) * HEAD, tip, tip - way.rotated(-0.7) * HEAD], color, 1.0)
