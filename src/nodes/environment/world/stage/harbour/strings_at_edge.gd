class_name StringsAtEdge
extends Node2D
## A puppet outside the picture is only heard: its strings lean out of the picture as high as it stands.

const POINTS := 9
## px between them where they leave the picture, and how much each trails
const APART := 5.0
## px they lean from the top of the picture to its edge
const LEANS := 74.0
const SAGS := 9.0
## px over which they come in once it is gone
const COMES := 56.0
## px from its place up to its hands
const HANDS := 22.0
## s in which they come and go with the scene
const FADES := 0.5

@export var cast: TakeCast
@export var color := Color(0.94, 0.86, 0.68, 0.35)
@export var strings := 4

var _shows := false
var _strength := 0.0
var _line := PackedVector2Array()
var _tones := PackedColorArray()


func _ready() -> void:
	_line.resize(POINTS)
	_tones.resize(POINTS)


func _process(delta: float) -> void:
	var is_on := cast.is_needed and cast.can_process()
	_strength = move_toward(_strength, float(is_on), delta / FADES)
	var is_out := false
	var view := _view()
	for puppet in cast.puppets:
		is_out = is_out or _strength > 0.0 and _out(puppet, view) > 0.0
	if is_out or _shows:
		queue_redraw()
	_shows = is_out


func _draw() -> void:
	var view := _view()
	for puppet in cast.puppets:
		var out := _out(puppet, view)
		if out > 0.0 and _strength > 0.0:
			_lean(view, puppet.global_position, minf(out / COMES, 1.0) * _strength)


func _lean(view: Rect2, place: Vector2, share: float) -> void:
	var side := signf(place.x - view.get_center().x)
	var edge := view.end.x if side > 0.0 else view.position.x
	var height := clampf(place.y - HANDS, view.position.y + 24.0, view.end.y - 8.0)
	for i in strings:
		var to := Vector2(edge, height + APART * i)
		var from := Vector2(edge - side * (LEANS + 3.0 * APART * i), view.position.y - 4.0)
		for k in POINTS:
			var t := k / (POINTS - 1.0)
			_line[k] = to_local(from.lerp(to, t) + Vector2(side * SAGS * 4.0 * t * (1.0 - t), 0.0))
			_tones[k] = Color(color, color.a * share * lerpf(0.15, 1.0, t))
		draw_polyline_colors(_line, _tones, 1.0)


## px it is outside of the picture, 0 while it is seen or not on
func _out(puppet: TakePuppet, view: Rect2) -> float:
	if not puppet.figure.visible:
		return 0.0
	var x := puppet.global_position.x
	return maxf(maxf(view.position.x - x, x - view.end.x), 0.0)


func _view() -> Rect2:
	return get_canvas_transform().affine_inverse() * get_viewport_rect()
