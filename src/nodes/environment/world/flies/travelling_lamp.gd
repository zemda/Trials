class_name TravellingLamp
extends Node2D
## The one lamp up here. It goes along with him on its line, and everything in the group LIT is lit by it.

signal went_out

const LIT := &"lamplit"
const LINE := 900.0
## world heights the glow from far below fades between, as laid out
const DEEP_SPAN := Vector2(-1200.0, 300.0)

## where it hangs, seen from him, x towards the middle of the shaft
@export var hangs := Vector2(78.0, -58.0)
## x of the middle of the shaft
@export var middle := 416.0
## where the glow from below was laid out from
@export var home := Vector2.ZERO
@export var follows := 3.6
## of the light towards the viewer, px
@export var before := 74.0
@export var swing_time := 1.9
## how hard a blow beside it sets it swinging (1/s)
@export var shoves := 5.5
## s after his death until it goes out, and after he is back until it burns again
@export var goes_out := 0.24
@export var comes_back := 0.15

var _player: Player
var _side := 1.0
var _angle := 0.0
var _turn := 0.0
var _speed := Vector2.ZERO
var _power := 1.0
var _wants := 1.0
var _was_dead := false
var _since := 0.0
var _time := 0.0
var _lit: Array[ShaderMaterial] = []
var _planes: Array[VistaPlane] = []

@onready var _body: Node2D = $Body
@onready var _light: Marker2D = $Body/Light


func _ready() -> void:
	_player = GameManager.get_player()
	# he is not at his place yet, and the sheets behind the level are built in the first frames
	for i in 12:
		await get_tree().process_frame
		if i == 1:
			go_to_him()
	_find_lit()


## there at once, without a swing
func go_to_him() -> void:
	global_position = _aim()
	_speed = Vector2.ZERO
	reset_physics_interpolation()


## a blow near it sets it swinging
func shove(at: Vector2) -> void:
	var away := global_position.x - at.x
	_turn += shoves * (1.0 if away >= 0.0 else -1.0) / (1.0 + absf(away) / 160.0)


func _physics_process(delta: float) -> void:
	_time += delta
	_follow_his_death(delta)
	var aim := _aim()
	var before_speed := _speed.x
	_speed += ((aim - global_position) * follows * follows - _speed * 2.0 * follows) * delta
	global_position += _speed * delta
	var pull := TAU / swing_time
	_turn += (-sin(_angle) * pull * pull - (_speed.x - before_speed) / delta * 0.0022 - _turn * 0.9) * delta
	_angle += _turn * delta
	_body.rotation = _angle
	_power = move_toward(_power, _wants, delta * (9.0 if _wants < _power else 3.0))


func _follow_his_death(delta: float) -> void:
	_since += delta
	if _player.is_dead != _was_dead:
		_was_dead = _player.is_dead
		_since = 0.0
		if not _was_dead:
			go_to_him()
	var before_wants := _wants
	_wants = float(_since < goes_out) if _was_dead else float(_since > comes_back or _power > 0.5)
	if _wants < before_wants:
		went_out.emit()


func _process(_delta: float) -> void:
	var flicker := 1.0 + 0.035 * sin(_time * 11.0) * sin(_time * 7.3 + 1.0) + 0.02 * sin(_time * 23.0)
	_body.modulate = Color(Color.WHITE * lerpf(0.12, 1.0, _power), 1.0)
	var at := _light.global_position
	for i in _lit.size():
		var seen := at if _planes[i] == null else _planes[i].behind(at)
		_lit[i].set_shader_parameter(&"lamp", Vector3(seen.x, seen.y, before))
		_lit[i].set_shader_parameter(&"lamp_power", _power * flicker)


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0.0, -LINE), Color(0.2, 0.15, 0.1), 2.0)
	draw_line(Vector2.ZERO, Vector2(0.0, -LINE), Color(0.36, 0.27, 0.18), 1.0)


func _aim() -> Vector2:
	var away := middle - _player.global_position.x
	if absf(away) > 24.0:
		_side = signf(away)
	return _player.global_position + Vector2(hangs.x * _side, hangs.y)


func _find_lit() -> void:
	for node: CanvasItem in get_tree().get_nodes_in_group(LIT):
		var paint := node.material as ShaderMaterial
		if paint != null and not _lit.has(paint):
			_lit.append(paint)
			var plane := node.get_viewport() as VistaPlane
			_planes.append(plane)
			var share := 1.0 if plane == null else plane.near_scale
			paint.set_shader_parameter(&"deep_span", DEEP_SPAN + Vector2.ONE * home.y * share)
