class_name HandCrow
extends Node2D
## sits on the elbow. It hears the hand before he sees it

enum { SITS, STARTS, FLIES, GONE, COMES }

const STARTLE := 0.08
const LEAP := Vector2(-70.0, -250.0)
const AWAY := Vector2(-190.0, -210.0)
const BEATS := 5.2
const FADES := Vector2(1.5, 2.2)
const COMES_FROM := Vector2(-120.0, -150.0)
const COMES_IN := 1.3
# of the near wing folded on its back and open, shoulder on the body
const SHOULDER := Vector2(5.0, -15.0)
const ARM := 15.0
const REST := Vector2(0.7, 4.2)
const CALLS := 0.9

var _does := SITS
var _clock := 0.0
var _side := 1.0
var _beat := 0.0
var _speed := Vector2.ZERO
var _home := Vector2.ZERO
var _next := 1.0
var _chance := RandomNumberGenerator.new()
var _look := RigSpring.new(7.0, 0.55)
var _duck := RigSpring.new(5.0, 0.5)
var _lean := RigSpring.new(4.0, 0.6)
var _spread := RigSpring.new(6.0, 0.7)
var _looks := 0.0
var _ducks := 0.0

@onready var _body: Sprite2D = $Body
@onready var _head: Sprite2D = $Body/Head
@onready var _near: Array[Sprite2D] = [$NearHand, $NearArm]
@onready var _far: Array[Sprite2D] = [$FarHand, $FarArm]


func _ready() -> void:
	_home = position
	_chance.seed = hash(global_position)
	_show()


## which way the hand will fall, it leaves the other way
func startle(side: float) -> void:
	if _does == STARTS or _does == FLIES:
		return
	_side = side
	_does = STARTS
	_clock = 0.0
	_ducks = 1.0
	set_process(true)


## a bell far off
func flinch() -> void:
	if _does == SITS:
		_duck.velocity += 9.0
		_spread.velocity += 5.0
		_looks = -_looks if _looks != 0.0 else 1.0


## looks up at him and calls
func call_out() -> void:
	if _does == SITS:
		_clock = 0.0
		_next = CALLS
		_looks = 0.0
		_ducks = -1.6
		_spread.velocity += 9.0


func come_back() -> void:
	if _does == SITS or _does == COMES:
		return
	_does = COMES
	_clock = 0.0
	set_process(true)


# asleep behind the edge of the picture
func seen(on: bool) -> void:
	set_process(on or _does != SITS)


func _process(delta: float) -> void:
	_clock += delta
	match _does:
		SITS:
			_sit(delta)
		STARTS:
			_spread.step(0.5, delta)
			if _clock >= STARTLE:
				_does = FLIES
				_clock = 0.0
				_beat = PI * 0.5
				_speed = LEAP * Vector2(_side, 1.0)
		FLIES:
			_fly(delta)
		COMES:
			_come(delta)
	_look.step(_looks, delta)
	_duck.step(_ducks, delta)
	_show()


func _sit(delta: float) -> void:
	_spread.step(0.0, delta)
	_lean.step(0.0, delta)
	if _clock < _next:
		return
	_clock = 0.0
	_next = _chance.randf_range(REST.x, REST.y)
	_looks = _chance.randf_range(-1.0, 1.0)
	_ducks = _chance.randf_range(0.0, 0.5) if _chance.randf() < 0.3 else 0.0


func _fly(delta: float) -> void:
	_ducks = 0.0
	_looks = 0.0
	_beat += delta * TAU * BEATS
	_spread.step(1.0, delta)
	_lean.step(-0.5, delta)
	_speed = _speed.lerp(AWAY * Vector2(_side, 1.0), 1.0 - exp(-2.0 * delta))
	position += _speed * delta
	modulate.a = 1.0 - smoothstep(FADES.x, FADES.y, _clock)
	if _clock >= FADES.y:
		_does = GONE
		set_process(false)


func _come(delta: float) -> void:
	var gone := minf(_clock / COMES_IN, 1.0)
	modulate.a = smoothstep(0.0, 0.3, gone)
	var left := 1.0 - gone
	position = _home + Vector2(COMES_FROM.x * _side * left, COMES_FROM.y * left * left - sin(gone * PI) * 12.0)
	# it glides and brakes with open wings
	_beat = lerpf(0.35, PI * 0.5, smoothstep(0.55, 0.85, gone)) if gone < 0.9 else _beat + delta * 9.0
	_spread.step(1.0 if gone < 0.92 else 0.0, delta)
	_lean.step(-0.7 * smoothstep(0.5, 0.8, gone), delta)
	if gone >= 1.0:
		_does = SITS
		position = _home
		_duck.velocity += 6.0
		_clock = 0.0


func _show() -> void:
	# it looks where it flies
	var faces := -_side if _does == FLIES or _does == STARTS else _side
	scale.x = faces
	_body.rotation = _lean.value
	_body.position.y = _duck.value * 3.0
	_head.rotation = _look.value * 0.35 + _duck.value * 0.3 - _lean.value * 0.8
	_head.scale.x = 1.0 - absf(_look.value) * 0.25
	var open := clampf(_spread.value, 0.0, 1.0)
	var shoulder := _body.transform * SHOULDER
	_wing(_near, shoulder, open, _beat, 1.0)
	_wing(_far, shoulder + Vector2(2.0, 0.0), open, _beat + 0.12, 0.8)


# folded it lies along the back, open we see it from its edge between two beats
func _wing(wing: Array[Sprite2D], at: Vector2, open: float, beat: float, size: float) -> void:
	var arm := Vector2(0.1, 0.4).lerp(Vector2(-0.18, -sin(beat)) * size, open)
	var hand := Vector2(0.05, 0.3).lerp(Vector2(-0.32, -sin(beat - 0.9)) * size, open)
	var broad := Vector2(0.98, -0.34).rotated(_body.rotation).lerp(Vector2(1.0, 0.12), open)
	wing[1].transform = Transform2D(broad, -_thick(arm), at)
	wing[0].transform = Transform2D(broad, -_thick(hand), at + arm * ARM * maxf(open, 0.25))


static func _thick(way: Vector2) -> Vector2:
	return way if way.length() > 0.14 else Vector2(0.0, -0.14)
