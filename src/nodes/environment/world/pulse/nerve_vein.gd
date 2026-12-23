class_name NerveVein
extends Line2D

const HEAD := &"head"
const STEP := 14.0
const WOBBLE := 2.6
const SPEED := 3200.0
const GONE := 1.2
const BRANCH := 0.6

## corners from the nerve on
@export var way := PackedVector2Array()
## px from the nerve to where it branches off
@export var further := 0.0

var _age := GONE
var _speed := SPEED

@onready var _light := material as ShaderMaterial


func _ready() -> void:
	if not way.is_empty():
		points = _grown()
	if further > 0.0:
		width *= BRANCH
	_listen()
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	_light.set_shader_parameter(HEAD, _age * _speed / float(texture.get_width()))
	set_process(_age < _gone())


## the light sets out, fast enough to be at its end after that many s
func shine(seconds := 0.0) -> void:
	_speed = SPEED if seconds <= 0.0 else _length() / seconds
	_age = -further / _speed
	set_process(true)


func lay(corners: PackedVector2Array) -> void:
	way = corners
	points = _grown()


func _listen() -> void:
	var halls := TurningHalls.of(self)
	if halls != null:
		halls.turned.connect(shine)


func _gone() -> float:
	return maxf(GONE, _length() / _speed + 0.4)


func _length() -> float:
	var length := 0.0
	for i in way.size() - 1:
		length += way[i].distance_to(way[i + 1])
	return length


func _grown() -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in way.size() - 1:
		var along := way[i + 1] - way[i]
		var side := along.orthogonal().normalized()
		var steps := maxi(roundi(along.length() / STEP), 1)
		for k in steps:
			var place := i * 31.0 + k
			line.append(way[i] + along * k / steps + side * WOBBLE * (sin(place * 1.7) + 0.6 * sin(place * 4.1)))
	line.append(way[-1])
	return line
