class_name GorgonFace
extends Node2D
## Her head. Its place is the joint of the neck. All snakes grow from its crown, so they feel every jerk of it.

const TURNED := &"turned"
const FROM := &"from"
const OPENS := &"opens"
const EYES := &"eyes"
const SIDE := &"side"
const HER := &"her"
const LIDS := &"lids"
const CLOCK := &"clock"
## px her eye lies before the plane he walks in
const EYE_DEPTH := 112.0
## a second, how fast his light follows him round
const TURNS := 9.0
const LEANS := 0.05
## with her mouth less open than that her fangs are behind her lip
const FANGS_AT := 0.12

## px that turn to stone in a second once she met her own look
@export var runs := 260.0
## px it draws back with the hiss and comes forward to look
@export var draws_back := 14.0
@export var neck: CanvasItem
## what she and her snakes are painted with, his light and hers fall on all of it
@export var skins: Array[ShaderMaterial]

var is_stone := false
## 0 shut, 1 wide open
var lids := 0.0
var turned := 0.0

var _tilt := RigSpring.new()
var _shift := RigSpringVector.new(2.2, 0.5)
var _jaw_turn := RigSpring.new()
var _wants := Vector2.ZERO
var _gapes := 0.0
var _breath := 0.0
var _clock := 0.0
var _glow := 0.0
var _gaze: PlayerGaze
var _side := 1.0
var _home := Vector2.ZERO
var _was := Transform2D()
var _is := Transform2D()

@onready var _skull: Sprite2D = $Skull
@onready var _jaws: Array[CanvasItem] = [$Jaw, $Tongue]
@onready var _lid: Sprite2D = $Skull/Lid
@onready var _fangs: Sprite2D = $Fangs
@onready var _parts: Array[CanvasItem] = [_skull, _lid, $Mouth, _fangs, $Jaw, $Tongue, neck]
@onready var _eye: Marker2D = $Skull/Eye
@onready var _crowns: Array[Node] = $Crowns.get_children()
@onready var _crumbs: CPUParticles2D = $Crumbs


func _ready() -> void:
	_home = position
	_tilt.frequency = 0.8
	_tilt.damping = 0.6
	_jaw_turn.frequency = 3.0
	_jaw_turn.damping = 0.5


func move(delta: float, him: Vector2) -> void:
	if not is_stone:
		_breath = fposmod(_breath + delta * 0.3, 1.0)
	var to := him - global_position
	_tilt.step(0.0 if is_stone else clampf(to.y / maxf(-to.x, 60.0) * -LEANS, -LEANS, LEANS * 2.0), delta)
	_shift.step(_wants + Vector2(0.0, 3.0 * sin(_breath * TAU)), delta)
	_jaw_turn.step(_gapes, delta)
	_was = _is
	_is = Transform2D(_tilt.value, _home + _shift.value)


func _process(delta: float) -> void:
	if is_stone:
		if turned == 0.0:
			_crumbs.restart()
		turned += runs * delta
		_paint_stone()
	transform = _was.interpolate_with(_is, Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0)
	for jaw in _jaws:
		jaw.set_instance_shader_parameter(OPENS, _jaw_turn.value)
	_lid.frame = roundi(lids * (_lid.vframes - 1))
	_fangs.visible = _jaw_turn.value > FANGS_AT
	_light(delta)


func crown(i: int) -> Vector2:
	return (_crowns[i] as Node2D).global_position


## in and up, then she looks
func hiss() -> void:
	_wants = Vector2(draws_back, -draws_back * 0.5)
	_gapes = 1.0


func stare() -> void:
	_wants = Vector2(-draws_back * 0.7, 0.0)
	_gapes = 0.06


func rest() -> void:
	_wants = Vector2.ZERO
	_gapes = 0.0


func recoil() -> void:
	_shift.velocity += Vector2(300.0, -160.0)
	_tilt.velocity += 1.1
	_wants = Vector2.ZERO
	_gapes = 0.9


func go_back(stone: bool) -> void:
	is_stone = stone
	turned = 2000.0 if stone else 0.0
	_breath = 0.0
	_gapes = 0.0
	_wants = Vector2.ZERO
	_shift.snap(Vector2.ZERO)
	_tilt.snap(0.0)
	_jaw_turn.snap(0.0)
	_is = Transform2D(0.0, _home)
	_was = _is
	_paint_stone()


func _light(delta: float) -> void:
	if _gaze == null:
		_gaze = PlayerGaze.of(self)
		return
	_side = move_toward(_side, float(_gaze.side), delta * TURNS)
	if is_stone:
		_glow = move_toward(_glow, 0.0, delta * 1.5)
	else:
		_glow = lids
		_clock += delta
	var eye := _eye.global_position
	for skin in skins:
		skin.set_shader_parameter(EYES, _gaze.eyes())
		skin.set_shader_parameter(SIDE, _side)
		skin.set_shader_parameter(HER, Vector3(eye.x, eye.y, EYE_DEPTH))
		skin.set_shader_parameter(LIDS, _glow)
		skin.set_shader_parameter(CLOCK, _clock)


func _paint_stone() -> void:
	for part in _parts:
		part.set_instance_shader_parameter(FROM, _eye.global_position)
		part.set_instance_shader_parameter(TURNED, turned)
