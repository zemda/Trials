class_name ChapelGait
extends RefCounted

signal footfall

# rear and front of the near side, then of the far one
const PAIRS: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 2)]
const SWING := 1.1
# the second foot of a pair
const LATE := 0.16
const LIFT := 76.0
const HOP := 22.0
# seconds until the pair in the air stands square, and the other one
const SQUARE := Vector2(0.18, 0.34)
const STARTS := 40.0
const STOPS := 130.0
# with one leg left: px a second while it pulls, for how long, and in between
const PULLS := Vector3(82.0, 1.4, 5.0)
const JERK := 190.0

var feet: Array[HouseFoot] = []
var beat := 2.0
# px a second the deep goes by
var speed := 32.0
var walked := 0.0
var flow := 0.0
# a bit for every foot that walks no more
var lame := 0

var _rests: Array[Vector2] = []
var _until_beat := 0.0
var _pair := 0
var _lifted := false
var _since_pull := INF


func _init(places: PackedVector2Array) -> void:
	for place in places:
		_rests.append(place)
		feet.append(HouseFoot.new())


func plant() -> void:
	walked = 0.0
	flow = speed
	_since_pull = INF
	for turn in PAIRS.size():
		for foot in _feet_of(turn):
			feet[foot].stand(_rests[foot] + Vector2(_ahead() - (0.0 if turn == 1 else speed * beat), 0.0))
	_pair = 0
	_wait()


# where it is now, x from her
func place_of(foot: int) -> Vector3:
	var at := feet[foot].at
	return Vector3(at.x - walked, at.y, at.z)


func _is_alone() -> bool:
	return (lame & 1) + (lame >> 1 & 1) + (lame >> 2 & 1) + (lame >> 3 & 1) == feet.size() - 1


func in_the_air() -> int:
	return feet.reduce(func(count: int, foot: HouseFoot) -> int: return count + int(foot.swings), 0)


func is_lame(foot: int) -> bool:
	return lame & (1 << foot) != 0


func walk(delta: float) -> void:
	if _is_alone():
		_since_pull += delta
		_flow_to(PULLS.x if _since_pull < PULLS.y else PULLS.z, JERK, delta)
	else:
		_flow_to(speed, STARTS, delta)
	_until_beat -= delta
	if not _lifted and _until_beat <= SWING:
		_lift()
	_swing(delta)
	if _until_beat <= 0.0:
		_until_beat += beat
		_lifted = false
		if _feet_of(_pair).any(func(foot: int) -> bool: return not is_lame(foot)):
			footfall.emit()
			_since_pull = 0.0
		_pair = 1 - _pair


func stand(delta: float) -> void:
	_flow_to(0.0, STOPS, delta)
	_swing(delta)


func square_up() -> void:
	var glide := flow * flow / (2.0 * STOPS)
	for turn in PAIRS.size():
		var time := SQUARE.x if _lifted == (turn == _pair) else SQUARE.y
		for foot in _feet_of(turn):
			if not is_lame(foot):
				feet[foot].step_to(_rests[foot] + Vector2(walked + glide, 0.0), time, HOP)
	_wait()


func _wait() -> void:
	_until_beat = beat
	_lifted = false


func _feet_of(turn: int) -> Array[int]:
	return [PAIRS[turn].x, PAIRS[turn].y]


# half the way she goes while a foot stands
func _ahead() -> float:
	return speed * (beat * 2.0 - SWING) * 0.5


func _flow_to(goal: float, rate: float, delta: float) -> void:
	flow = move_toward(flow, goal, rate * delta)
	walked += flow * delta


func _lift() -> void:
	_lifted = true
	var late := 0.0
	for foot in _feet_of(_pair):
		if is_lame(foot):
			continue
		var time := _until_beat + late
		feet[foot].step_to(_rests[foot] + Vector2(walked + speed * time + _ahead(), 0.0), time, LIFT)
		late = LATE


func _swing(delta: float) -> void:
	for foot in feet:
		if foot.swings:
			foot.swing(delta)
		else:
			foot.rests += delta
