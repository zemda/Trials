class_name StringShape
extends RefCounted
## How far a tied string hangs from the straight line between its ends, as the sum of its tones. It swings the same at any tick rate.

const TONES := 8
## px and px/s under which it stands still
const STILL := 0.06

var _tones: Array[RigSpring] = []
var _before := PackedFloat32Array()


func _init() -> void:
	for k in TONES:
		_tones.append(RigSpring.new(4.0 * (k + 1), 0.1))
	_before.resize(TONES)


## Hz of the lowest tone, and how fast they die away
func tune(pitch: float, damping: float) -> void:
	for k in TONES:
		_tones[k].frequency = pitch * (k + 1)
		_tones[k].damping = damping


## load is the px it gives when somebody stands in the middle, at runs from 0 to 1
func step(delta: float, load := 0.0, at := 0.5) -> void:
	for k in TONES:
		var n := (k + 1) * PI
		_before[k] = _tones[k].value
		_tones[k].step(8.0 * load / (n * n) * sin(n * at), delta)


## how deep it hangs at one place while its load is at the other, as a share of the depth there
static func loaded(at: float, load_at: float) -> float:
	var here := 0.0
	var there := 0.0
	for k in range(1, TONES + 1):
		var pull := sin(k * PI * load_at) / (k * k)
		here += pull * sin(k * PI * at)
		there += pull * sin(k * PI * load_at)
	return here / there if there > 0.0001 else 0.0


## a blow at one place, px/s
func strike(speed: float, at: float) -> void:
	for k in TONES:
		var n := k + 1
		_tones[k].velocity += speed * sin(n * PI * at) / (1.0 + 0.35 * k * k)


## hangs through by so much without moving
func slacken(belly: float) -> void:
	for k in TONES:
		_tones[k].snap(belly if k == 0 else 0.0)
		_before[k] = _tones[k].value


func offset(at: float) -> float:
	var sum := 0.0
	for k in TONES:
		sum += _tones[k].value * sin((k + 1) * PI * at)
	return sum


func blend(fraction: float, into: PackedFloat32Array) -> void:
	for k in TONES:
		into[k] = lerpf(_before[k], _tones[k].value, fraction)


func is_still() -> bool:
	for tone in _tones:
		if absf(tone.value) > STILL or absf(tone.velocity) > STILL * 10.0:
			return false
	return true
