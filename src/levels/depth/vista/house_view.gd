class_name HouseView
extends ColorRect
## Her whole house, which its shader draws as one room. Hands it his look, her eyes and the morning that comes when she is gone.

## a second, how fast his light swings round
const TURNS := 9.0
## a second, how fast the hall fills with hers
const FLARES := 12.0
## px she may be behind the middle of the view
const BEHIND := 100.0
const VIEW := &"view_center"
const EYES := &"eyes"
const SIDE := &"side"
const HER := &"her"
const GOLD := &"gold"
const DAWN := &"dawn"
const STIRS := &"stirs"
const LOWERED := &"lowered"
const BIRDS := &"birds"
const WOUND := &"wound"
const COIL := &"coil"

## px/s the column of snakes winds itself up while he does not look at it
@export var winds := 11.0
@export_group("The giant outside")
## x behind which he sees whoever looks at him
@export var greets_from := 6400.0
## turns his arm goes down
@export var lowers := -0.45
@export_range(1.0, 20.0, 0.5) var lowers_for := 7.0
## where birds sit in his picture while he holds his arm up, and where they come down when he moves it
@export var perches: PackedVector2Array
@export var rests: PackedVector2Array
@export_range(1.0, 20.0, 0.5) var flight := 4.5

var _paint: ShaderMaterial
var _plane: VistaPlane
var _gaze: PlayerGaze
var _morning: CanvasItem
var _her: MaskLook
var _side := 1.0
var _gold := 0.0
var _stirs := 0.0
var _wound := 0.0
var _coil := Vector3.ZERO
var _greeted := 0.0
## s since he moved
var _flown := 0.0
var _birds := PackedVector4Array()


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_show)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_show)


func _ready() -> void:
	_paint = material as ShaderMaterial
	_plane = get_viewport() as VistaPlane
	_coil = _paint.get_shader_parameter(COIL)
	_birds.resize(perches.size())
	_fly()


func _process(delta: float) -> void:
	if _gaze == null and not _find_them():
		return
	_side = move_toward(_side, float(_gaze.side), delta * TURNS)
	_stirs += delta
	if (_coil.x - _gaze.eyes().x) * _side < 0.0:
		_wound += winds * absf(_side) * delta
	_meet_her(delta)
	if _dawn() < 1.0:
		_greeted = 0.0
	elif _gaze.side > 0 and _gaze.eyes().x > greets_from:
		_greeted = minf(_greeted + delta / lowers_for, 1.0)
	_scare(delta)


func _find_them() -> bool:
	_gaze = PlayerGaze.of(self)
	for gorgon in get_tree().root.find_children("*", "Gorgon", true, false):
		_morning = gorgon.get(&"dawn") as CanvasItem
	return _gaze != null


## the nearest of hers that looks to the left
func _meet_her(delta: float) -> void:
	var middle := _plane.view_center()
	var nearest := INF
	var met: MaskLook = null
	for look in _gaze.others:
		var far := look.eyes().distance_squared_to(middle)
		if look.global_transform.x.x < 0.0 and look.global_position.x > middle.x - BEHIND and far < nearest:
			nearest = far
			met = look
	if met != _her:
		_her = met
		_gold = 0.0
	_gold = move_toward(_gold, met.modulate.a if met != null else 0.0, delta * FLARES)


func _scare(delta: float) -> void:
	var ends := flight + perches.size()
	if (_greeted == 0.0 and _flown == 0.0) or (_greeted > 0.0 and _flown == ends):
		return
	_flown = 0.0 if _greeted == 0.0 else minf(_flown + delta, ends)
	_fly()


func _fly() -> void:
	for i in _birds.size():
		var t := clampf((_flown - 0.27 * i) / (flight + 0.4 * i), 0.0, 1.0)
		var from := perches[i]
		var to := rests[i]
		var at := from.bezier_interpolate(from + Vector2(-34.0 - 7.0 * i, -46.0), to + Vector2(30.0 - 24.0 * i, -62.0 - 5.0 * i), to, smoothstep(0.0, 1.0, t))
		var flies := t > 0.0 and t < 1.0
		var beat := sin(_flown * (31.0 + i)) if t < 0.62 or t > 0.9 else 0.35
		_birds[i] = Vector4(at.x, at.y, beat, 1.0 if flies else 0.5)
	_paint.set_shader_parameter(BIRDS, _birds)


func _dawn() -> float:
	return _morning.modulate.a if is_instance_valid(_morning) else 0.0


func _show() -> void:
	if _gaze == null or _plane.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	position = _plane.base
	size = _plane.size
	_paint.set_shader_parameter(VIEW, _plane.view_center())
	_paint.set_shader_parameter(EYES, _gaze.eyes())
	_paint.set_shader_parameter(SIDE, _side)
	_paint.set_shader_parameter(GOLD, _gold)
	_paint.set_shader_parameter(DAWN, _dawn())
	_paint.set_shader_parameter(STIRS, _stirs)
	_paint.set_shader_parameter(WOUND, _wound)
	_paint.set_shader_parameter(LOWERED, lowers * smoothstep(0.0, 1.0, _greeted))
	if _her != null:
		var hers := _her.eyes()
		_paint.set_shader_parameter(HER, Vector4(hers.x, hers.y, hers.x - _her.far, hers.x))
