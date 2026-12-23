class_name Gaze
extends RefCounted

const LATE := Vector2(0.3, 0.9)
const TURN := Vector2(0.05, 0.1)
const STOP := Vector2(0.3, 0.8)
const STARE := Vector2(0.9, 2.4)
const ELSEWHERE := Vector2(2.5, 6.0)
const STOPS := 0.3
const INTEREST := Vector2i(2, 3)

var picture := 0

var _pictures := 1
var _goal := 0
var _wait := 0.0
var _hold := ELSEWHERE
var _interest := 0
var _sees_him := false
var _dice := RandomNumberGenerator.new()


func _init(pictures: int, dice_seed: int) -> void:
	_pictures = pictures
	_dice.seed = dice_seed
	picture = _dice.randi_range(0, pictures - 1)
	_goal = picture


func follow(side: float, delta: float) -> void:
	var sees_him := is_finite(side)
	if sees_him and not _sees_him:
		_interest = _dice.randi_range(INTEREST.x, INTEREST.y)
		_wait = minf(_wait, _between(LATE))
	_sees_him = sees_him
	_wait -= delta
	if _wait > 0.0:
		return
	if picture == _goal:
		_choose(side)
	else:
		picture += signi(_goal - picture)
	if picture == _goal:
		_wait = _between(_hold)
	else:
		_wait = _between(STOP if _dice.randf() < STOPS else TURN)


func forget() -> void:
	_sees_him = false


func _choose(side: float) -> void:
	if _sees_him and _interest > 0:
		_interest -= 1
		_goal = roundi((side + 1.0) * 0.5 * (_pictures - 1))
		_hold = STARE
	else:
		_interest = _dice.randi_range(INTEREST.x, INTEREST.y)
		_goal = _dice.randi_range(0, _pictures - 1)
		_hold = ELSEWHERE


func _between(span: Vector2) -> float:
	return _dice.randf_range(span.x, span.y)
