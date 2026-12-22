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

@onready var _light := material as ShaderMaterial


func _ready() -> void:
	points = _grown()
	if further > 0.0:
		width *= BRANCH
	TurningHalls.of(self).turned.connect(_start)
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	_light.set_shader_parameter(HEAD, _age * SPEED / float(texture.get_width()))
	set_process(_age < GONE)


func _start() -> void:
	_age = -further / SPEED
	set_process(true)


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
