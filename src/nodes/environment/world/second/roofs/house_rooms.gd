class_name HouseRooms
extends Sprite2D
## the rooms of a thrown house: the lamps in it throw their light from where they hang, the storm outside keeps its side while the house turns

const STORM := Vector2(-0.56, -0.62)

## one for every room, row by row
@export var lamps: Array[Plumb]
## how strong each of them is
@export var power: PackedFloat32Array
## what else hangs in there
@export var hanging: Array[Plumb]

var _time: AirTime
var _seconds := NAN
var _turned := NAN
## between two ticks the house is drawn between these
var _from := 0.0
var _to := 0.0
var _light := PackedVector3Array()

@onready var _house := get_parent() as Node2D
@onready var _paint := material as ShaderMaterial


func _ready() -> void:
	_time = AirTime.of(self)
	_light.resize(lamps.size())
	_from = _house.rotation
	_to = _from
	_show(_from, 0.0)


func _physics_process(_delta: float) -> void:
	_from = _to
	_to = _house.rotation


func _process(_delta: float) -> void:
	var turned := _to
	if is_physics_interpolated_and_enabled():
		turned = lerpf(_from, _to, Engine.get_physics_interpolation_fraction())
	var seconds := _time.seconds if _time != null else 0.0
	if seconds != _seconds or turned != _turned:
		_show(turned, seconds)


func _show(turned: float, seconds: float) -> void:
	_seconds = seconds
	_turned = turned
	for thing in hanging:
		thing.hang(turned, seconds)
	for i in lamps.size():
		lamps[i].hang(turned, seconds)
		_light[i] = Vector3(lamps[i].place.x, lamps[i].place.y, power[i])
	_paint.set_shader_parameter(&"lamps", _light)
	_paint.set_shader_parameter(&"storm", STORM.rotated(-turned))
