class_name VeinThread
extends Line2D
## a branch of the vein on its way over the skin to what it moves

const STEP := 9.0
const LIGHT := &"light"
const GLOW := &"glow"
const DARK := -1000.0
## how much of it glows while its beat is written, so it is seen where that will go
const WAITS := 0.22
const LIVE := 0.75

var _length := 0.0

@onready var _skin := material as ShaderMaterial


## `sag` is how far it hangs down on its way, a part of its length
func lay(from: Vector2, to: Vector2, sag: float) -> void:
	var way := to - from
	var low := way.orthogonal() if way.x < 0.0 else -way.orthogonal()
	low = -low if low.y < 0.0 else low
	var count := maxi(ceili(way.length() / STEP), 2)
	var line := PackedVector2Array()
	for i in count + 1:
		var t := float(i) / count
		var hang := 4.0 * t * (1.0 - t)
		var wander := sin(t * TAU * way.length() / 74.0 + from.x) * 0.03
		line.append(from + way * t + low * hang * (sag + wander))
	points = line
	_length = 0.0
	for i in count:
		_length += line[i].distance_to(line[i + 1])


## `gone` 0 at the knot, 1 at the far end, more and all of it glows and calms again
func shine(gone: float, left: float) -> void:
	_skin.set_shader_parameter(LIGHT, _length * gone if gone < 1.0 else DARK)
	_skin.set_shader_parameter(GLOW, LIVE * left if gone >= 1.0 else 0.0)


func rest(written: bool) -> void:
	_skin.set_shader_parameter(LIGHT, DARK)
	_skin.set_shader_parameter(GLOW, WAITS if written else 0.0)
