@abstract
class_name Dangle
extends Node2D
## A chain of points that hangs from its origin, gives way to the wind and to the player and sleeps off screen.

const GRAVITY := 700.0
const KEEP := 0.985
const PUSH_SPEED := 0.25
## px every point stays below the one above, so a loose end never folds up
const DROP := 4.0

## how far the wind leans it, in radians
@export_range(0.0, 1.0) var sway := 0.05
## px around the player it keeps out of, 0 for none
@export var push_radius := 12.0

## where the points are now, blended between the last two ticks
var points := PackedVector2Array()

var _body := VerletBody.new()
var _before := PackedVector2Array()
var _reach := 0.0
var _player: Node2D


func _physics_process(delta: float) -> void:
	for i in _before.size():
		_before[i] = _body.points[i]
	_body.step(Vector2(GRAVITY * sway * Breeze.at(global_position.x), GRAVITY), delta)
	if push_radius > 0.0 and is_instance_valid(_player):
		_body.push_out(_player_here(), push_radius, PUSH_SPEED)
		if _body.pinned[-1] == 0:
			for i in range(1, _body.points.size()):
				_body.points[i].y = maxf(_body.points[i].y, _body.points[i - 1].y + DROP)


func _process(_delta: float) -> void:
	var fraction := Engine.get_physics_interpolation_fraction()
	for i in points.size():
		points[i] = _before[i].lerp(_body.points[i], fraction)


func add_link(length: float) -> void:
	if _body.points.is_empty():
		_body.pinned[_body.add_point(Vector2.ZERO)] = 1
	_reach += length
	var last := _body.points.size() - 1
	_body.link(last, _body.add_point(_body.points[last] + Vector2.DOWN * length))


## call once after the last link
func settle() -> void:
	_body.keep = KEEP
	points = _body.points.duplicate()
	_before = points.duplicate()
	_player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	var enabler := VisibleOnScreenEnabler2D.new()
	enabler.rect = Rect2(Vector2.ZERO, Vector2.ZERO).grow(_reach + 16.0)
	add_child(enabler)


func _player_here() -> Vector2:
	var chest := _player.global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT
	var plane := get_viewport() as VistaPlane
	return to_local(plane.behind(chest) if plane != null else chest)
