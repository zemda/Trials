class_name TickView
extends Node2D
## Draws a pose blended between its last two physics ticks, so planted feet stay put at any refresh rate.
## A pose needs copy_from(other) and blend(a, b, t), the painter is called as paint(canvas, pose).

var painter: Callable
var manual_fraction := -1.0
var own_space := true

var _previous: RefCounted
var _current: RefCounted
var _shown: RefCounted
var _fresh := true
var _captured := false


func _ready() -> void:
	if own_space:
		top_level = true
		global_transform = Transform2D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func setup(pose_script: GDScript, paint: Callable) -> void:
	_previous = pose_script.new()
	_current = pose_script.new()
	_shown = pose_script.new()
	painter = paint


func shown_pose() -> RefCounted:
	return _shown


func restart() -> void:
	_fresh = true


func capture(pose: RefCounted) -> void:
	var swap := _previous
	_previous = _current
	_current = swap
	_current.copy_from(pose)
	if _fresh:
		_previous.copy_from(pose)
		_fresh = false
	_captured = true


func _process(_delta: float) -> void:
	if _captured:
		queue_redraw()


func _draw() -> void:
	if not _captured:
		return
	var fraction := manual_fraction
	if fraction < 0.0:
		fraction = Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0
	_shown.blend(_previous, _current, fraction)
	painter.call(self, _shown)
	_draw_over(_shown)


func _draw_over(_pose: RefCounted) -> void:
	pass
