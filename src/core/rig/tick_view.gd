class_name TickView
extends Node2D
## Draws a pose blended between its last two physics ticks, so planted feet stay put at any refresh rate.
## a pose needs copy_from(other), blend(a, b, t) and carry(by), the painter paint(canvas, pose)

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


func current_pose() -> RefCounted:
	return _current


func shown_pose() -> RefCounted:
	return _shown


## where it is still drawn while this tick runs
func last_pose() -> RefCounted:
	return _previous


func restart() -> void:
	_fresh = true


## put down somewhere near, the pose still blends from the last one
func carry(by: Vector2) -> void:
	_current.carry(by)


## takes a finished pose over and gives back an old one to write the next into
func capture(pose: RefCounted) -> RefCounted:
	var spare := _previous
	_previous = _current
	_current = pose
	if _fresh:
		_previous.copy_from(pose)
		_fresh = false
	_captured = true
	return spare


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
