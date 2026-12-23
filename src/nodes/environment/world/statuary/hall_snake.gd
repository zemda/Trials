class_name HallSnake
extends Node2D
## One of her snakes in the hall. It rears up before she looks and lies down after it. While she only hisses it stays down.

const GAPE := &"gape"
const CALLED := &"called"
const ROLL := &"roll"
## its jaw opens that far
const JAW := 0.95
## of its jaws, then its eyes are dark
const ASLEEP := -0.44

## of its head from here, down and up
@export var lies := Vector2(5.0, -20.0)
@export var rears := Vector2(-4.0, -54.0)
@export_range(-180.0, 180.0, 1.0, "radians_as_degrees") var lies_turned := PI
@export_range(-180.0, 180.0, 1.0, "radians_as_degrees") var rears_turned := PI
## where its neck begins and which way it leaves
@export var root := Vector2(12.0, 0.0)
@export var grows := Vector2(30.0, -44.0)
## what of it lies round a shaft
@export var wound: CanvasItem

var _her: MaskLook
var _up := RigSpring.new(2.4, 0.62)
var _turn := RigSpring.new(3.1, 0.55)
var _jaws := RigSpring.new(4.0, 0.7, ASLEEP)
var _clock := 0.0

@onready var _neck: Line2D = $Neck
@onready var _head: Sprite2D = $Head
@onready var _jaw: Sprite2D = $Head/Jaw


func _ready() -> void:
	_clock = global_position.x
	for part: CanvasItem in [_neck, _head, _jaw]:
		part.set_instance_shader_parameter(ROLL, -1.0)


func _process(delta: float) -> void:
	if _her == null and not _find_her():
		return
	var awake := 1.0 if _her.modulate.a > 0.0 else 0.0
	_clock += delta
	_up.step(awake, delta)
	_turn.step(awake, delta)
	_jaws.step(1.0 if awake > 0.0 else ASLEEP, delta)
	_show()


## the nearest of hers that looks to the left
func _find_her() -> bool:
	var gaze := PlayerGaze.of(self)
	if gaze == null:
		return false
	for look in gaze.others:
		if look.global_transform.x.x < 0.0 and (_her == null or global_position.distance_squared_to(look.eyes()) < global_position.distance_squared_to(_her.eyes())):
			_her = look
	return _her != null


func _show() -> void:
	var up := _up.value
	var sways := Vector2(sin(_clock * 2.9), 0.7 * sin(_clock * 4.1 + 1.0)) * 1.6 * up + Vector2(0.0, 0.5 * sin(_clock * 1.6)) * (1.0 - up)
	var at := lies.lerp(rears, up) + sways
	var turned := lerp_angle(lies_turned, rears_turned, _turn.value) + 0.05 * sin(_clock * 3.3) * up
	var heading := Vector2.from_angle(turned)
	_head.position = at
	_head.rotation = turned
	_jaw.rotation = JAW * maxf(_jaws.value, 0.0)
	var last := _neck.get_point_count() - 1
	for i in last + 1:
		_neck.set_point_position(i, SnakeCurve.hermite(at, root, heading * -34.0, -grows, i / float(last)))
	for part: CanvasItem in [_neck, _head, _jaw]:
		part.set_instance_shader_parameter(GAPE, _jaws.value)
		part.set_instance_shader_parameter(CALLED, up)
	if wound != null:
		wound.set_instance_shader_parameter(CALLED, up * 0.5)
