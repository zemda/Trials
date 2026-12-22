class_name Gaze
extends RefCounted
## Where one creature looks: it sees the player late, turns its head picture by picture with stops on the way and loses interest again.

## seconds until it has noticed him, from the shortest to the longest
const LATE := Vector2(0.3, 0.9)
const TURN := Vector2(0.05, 0.1)
const STOP := Vector2(0.3, 0.8)
const STARE := Vector2(0.9, 2.4)
const ELSEWHERE := Vector2(2.5, 6.0)
const STOPS := 0.3
## how often it looks at him before something else is more interesting
const INTEREST := Vector2i(2, 3)

## which picture of its head shows, from looking left to looking right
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


## side is where he is, from -1 for left to 1 for right, INF when it cannot see him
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


## the next time he has to be noticed again
func forget() -> void:
	_sees_him = false


# asks once where he is and does not follow him from there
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
