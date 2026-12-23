class_name EmptyHand
extends Node2D
## The hand over the beam. It jumps with each string that snaps, and with the last one it comes down behind him: nobody is in it.

const BREATH := 2.5
const PERIOD := 8.0
const JUMP := 7.0
## jumps per second
const CALMS := 3.2
const DROP := 1300.0
const WEIGHT := 520.0
const LEANS := -0.13
const GONE := 3.0

# off the place it hangs at, the sheet may move that place
var _off := Vector2.ZERO
var _clock := 0.0
var _jump := 0.0
var _falls := -1.0
var _strings: Array[ColorRect] = []
var _ends := PackedFloat32Array()
# s since each of them snapped, below 0 it holds
var _loose := PackedFloat32Array()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	for child in get_children():
		if child is ColorRect:
			_strings.append(child)
			_ends.append(child.position.y)
	_loose.resize(_strings.size())
	reset()
	for beam: StringBeam in LevelManager.of(self).find_children("*", "StringBeam", true, false):
		beam.snapped.connect(_let_go)
		beam.fell.connect(_fall)


func reset() -> void:
	_jump = 0.0
	_falls = -1.0
	_loose.fill(-1.0)
	for i in _strings.size():
		_strings[i].position.y = _ends[i]
	_hang(Vector2.ZERO)
	rotation = 0.0
	show()


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, PERIOD)
	_jump = move_toward(_jump, 0.0, delta * CALMS)
	var off := Vector2(0.0, BREATH * sin(_clock / PERIOD * TAU) - JUMP * sin(_jump * PI))
	for i in _strings.size():
		if _loose[i] >= 0.0:
			_loose[i] += delta
			_strings[i].position.y = _ends[i] + 0.5 * DROP * _loose[i] * _loose[i]
	if _falls >= 0.0:
		_falls += delta
		off.y += 0.5 * WEIGHT * _falls * _falls
		rotation = LEANS * _falls * _falls
		visible = _falls < GONE
	_hang(off)


func _hang(off: Vector2) -> void:
	position += off - _off
	_off = off


func _let_go(nth: int) -> void:
	_jump = 1.0
	if nth < _strings.size():
		_loose[nth] = 0.0


func _fall() -> void:
	_falls = 0.0
