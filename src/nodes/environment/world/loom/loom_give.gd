class_name LoomGive
extends Node
## The cloth gives where he is, rings where he lands and jumps when the batten beats.

const RINGS := 4
## seconds until a ring is gone
const RING_LIFE := 1.6

@export var rest_depth := 1.7
@export var radius := 52.0
## px under his feet the cloth is pulled to
@export var pull := 9.0
## strength of a ring per px/s he lands with
@export var landing := 0.0045
## px/s the cloth goes down with the batten
@export var blow := 90.0

var _rings: Array[Vector4] = []
var _next := 0
var _rings_left := 0.0
var _x := RigSpring.new(3.4, 0.45)
var _y := RigSpring.new(3.4, 0.45)
var _depth := RigSpring.new(2.6, 0.32)
var _jolt := RigSpring.new(9.0, 0.28)
var _falling := 0.0
var _inside := false
var _cloth: LoomCloth
var _paint: ShaderMaterial
var _player: Player


func _ready() -> void:
	_cloth = get_parent()
	_player = GameManager.get_player()
	_paint = (_cloth.get_node(^"Stitches") as ColorRect).material
	(_cloth.get_node(^"Batten") as LoomBatten).beaten.connect(func() -> void: _jolt.velocity += blow)
	for i in RINGS:
		_rings.append(Vector4(0.0, 0.0, RING_LIFE, 0.0))


func _physics_process(delta: float) -> void:
	var at := _cloth.to_local(_player.global_position) - _cloth.corner() + Vector2(0.0, 3.0)
	var inside := _cloth.holds(at)
	if inside:
		_follow(at)
	_inside = inside
	_x.step(at.x if inside else _x.value, delta)
	_y.step(at.y + pull if inside else _y.value, delta)
	_depth.step(rest_depth if inside else 0.0, delta)
	_jolt.step(0.0, delta)
	_paint.set_shader_parameter(&"him", Vector3(at.x, at.y - 15.0, float(inside)))
	_paint.set_shader_parameter(&"dent", Vector4(_x.value, _y.value, _depth.value, radius))
	_paint.set_shader_parameter(&"jolt", _jolt.value)
	if _rings_left > 0.0:
		_rings_left -= delta
		for i in RINGS:
			_rings[i].z = minf(_rings[i].z + delta, RING_LIFE)
		_paint.set_shader_parameter(&"rings", _rings)
		_paint.set_shader_parameter(&"ringing", RINGS if _rings_left > 0.0 else 0)


## a spot from its upper left corner
func ring(at: Vector2, strength: float) -> void:
	_rings[_next] = Vector4(at.x, at.y, 0.0, strength)
	_rings_left = RING_LIFE + 0.1
	_next = (_next + 1) % RINGS


func _follow(at: Vector2) -> void:
	if not _inside:
		_x.snap(at.x)
		_y.snap(at.y + pull)
	if _player.is_on_floor():
		if _falling > 60.0:
			ring(at, _falling * landing)
			_depth.velocity += _falling * landing * 14.0
		_falling = 0.0
	else:
		_falling = _player.velocity.y
