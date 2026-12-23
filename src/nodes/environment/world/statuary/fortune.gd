class_name Fortune
extends Gamble
## blind, her palm on the paving: the lamp at one ear and then the other, and her hand tilts to that side
## the lamp stands while she takes him up, only then her dice fall

## s until she has him in her hand
const TAKES := 0.45
## how far her arm lifts him, and the fingers come over him, in radians
const LIFTS := 0.07
const CLOSES := 0.3
const SHUT := 1.0
## from where he is set down to the paving under him
const FLOOR := Vector2(0.0, 8.0)
## where she lets go, and how far the arm goes on
const FORWARD := Vector2(2.45, 2.75)
const BACK := Vector2(0.75, 1.25)
## s per radian of the swing, and until the arm lies on the paving again
const SWINGS := 0.17
const SETTLES := 1.4
## how far her hand tilts, in radians, and px from its middle to the side it stands on then
const TILTS := 0.24
const HALF := 27.0
## it lies on its side long before her lamp burns alone
const EAGER := 3.5
## what is left of a change after a tick
const LAGS := 0.7

var _stood := Vector2.ZERO
var _turn := 0.0
var _tilt := 0.0

@onready var _ear_ahead: CanvasItem = $EarAhead/Lit
@onready var _ear_behind: CanvasItem = $EarBehind/Lit
@onready var _arm: Node2D = $Arm
@onready var _hand: Node2D = $Hand
@onready var _palm: Marker2D = $Hand/Palm
@onready var _wrist: Marker2D = $Hand/Wrist
@onready var _fingers: Node2D = $Hand/Fingers
@onready var _shine: CanvasItem = $Shine
@onready var _lies := _hand.position - _arm.position
@onready var _hangs := _arm.position.angle_to_point(_hand.position + _wrist.position)


func _ready() -> void:
	super()
	$CoinsAhead.position = ahead * TILE + FLOOR
	$CoinsBehind.position = behind * TILE + FLOOR


func _point(lean: float) -> void:
	_ear_ahead.visible = lean >= 0.0
	_ear_behind.visible = lean < 0.0
	_hold(_turn, lerpf(clampf(lean * EAGER, -1.0, 1.0), _tilt, LAGS))


## her arm about the shoulder, the hand about the side it stands on, and the sleeve goes after the wrist
func _hold(turn: float, tilt: float) -> void:
	_turn = turn
	_tilt = tilt
	var over := tilt * TILTS
	var lies := Transform2D(over, _lies + Vector2.UP * HALF * absf(sin(over)))
	_hand.transform = Transform2D(turn, _arm.position) * lies
	_arm.rotation = _arm.position.angle_to_point(_hand.transform * _wrist.position) - _hangs


func _seat() -> Vector2:
	return _palm.global_position


func _play() -> void:
	_stood = _player.global_position
	_player.carry(Vector2.ZERO)
	_show = create_tween()
	_show.pause()
	_show.tween_method(_take, 0.0, 1.0, TAKES).set_trans(Tween.TRANS_SINE)
	_show.tween_callback(_roll)


func _take(part: float) -> void:
	_hold(LIFTS * part, _tilt)
	_fingers.rotation = CLOSES * part
	if _player.is_carried:
		_player.global_position = _stood.lerp(_seat(), part)


func _roll() -> void:
	_is_lucky = randf() < chance
	super._play()


func _swing(way: GambleWay) -> void:
	var to := _reach(way).x
	_show.tween_callback(_shine.hide)
	_show.tween_method(_carry_to, LIFTS, to, to * SWINGS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _carry_to(angle: float) -> void:
	_hold(angle, _tilt * LAGS)
	if _player.is_carried:
		_player.velocity = (_seat() - _player.global_position) * Engine.physics_ticks_per_second


func _throw(way: GambleWay) -> void:
	super(way)
	var arm := create_tween()
	arm.tween_method(_raise, _reach(way).x, _reach(way).y, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	arm.parallel().tween_property(_fingers, ^"rotation", 0.0, 0.1)
	arm.tween_method(_raise, _reach(way).y, 0.0, SETTLES).set_trans(Tween.TRANS_SINE)
	arm.tween_property(_fingers, ^"rotation", SHUT, 0.5)


func _raise(angle: float) -> void:
	_hold(angle, 0.0)


func _reach(way: GambleWay) -> Vector2:
	return FORWARD if way == _ahead else BACK


func _set_down(way: GambleWay) -> void:
	super(way)
	if way == _behind and not _player.is_dead:
		_begin_again()


## the flag where he lands is his again and those up to her have not seen him yet, else dying were the shorter way
## whoever stood between them is back in his place
func _begin_again() -> void:
	var flags := get_tree().get_nodes_in_group(Checkpoint.GROUP)
	var here: Checkpoint = null
	for flag: Checkpoint in flags:
		if here == null or _off(flag) < _off(here):
			here = flag
	here.take()
	var from := global_position.x
	for flag: Checkpoint in flags:
		if flag != here and flag.global_position.x > here.global_position.x and flag.global_position.x < global_position.x:
			flag.forget()
			from = minf(from, flag.global_position.x)
	for thing in get_tree().get_nodes_in_group(LevelManager.RESETS):
		var at := thing as Node2D
		if at != null and at.global_position.x > from and at.global_position.x < global_position.x:
			at.call(&"reset")


func _off(flag: Checkpoint) -> float:
	return absf(flag.global_position.x - _player.global_position.x)
