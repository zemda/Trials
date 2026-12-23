class_name HouseGait
extends RefCounted

signal foot_down(foot: HouseFoot)

const NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(0, 3), Vector2i(0, 3), Vector2i(1, 2)]
# x at a stroll, y at a trot
const PACES := Vector2(50.0, 130.0)
const SWING := Vector2(0.52, 0.34)
const STANCE := Vector2(1.45, 0.42)
const LIFT := Vector2(26.0, 40.0)
const APART := Vector2(0.3, 0.1)
const LOOSE := 7.0
# share of a stride a foot may stay behind
const REACH := 0.72

var feet: Array[HouseFoot] = []
# func(place: Vector2) -> float, how high it is there over the bed of the water
var ground := Callable()
# 1 when the foot that is most behind has to go
var drag := 0.0

var _rests: Array[Vector2] = []
var _since_lift := 1.0
var _bulk := 1.0
var _tempo := 1.0


func _init(half_width: float, depth: float, bulk := 1.0) -> void:
	_bulk = bulk
	_tempo = sqrt(bulk)
	for z: float in [0.0, depth]:
		for x: float in [-half_width, half_width]:
			_rests.append(Vector2(x, z))
			feet.append(HouseFoot.new())


func plant(at: Vector2) -> void:
	for i in feet.size():
		feet[i].stand(at + _rests[i], _ground_at(at + _rests[i]))
	_since_lift = 1.0
	drag = 0.0


func in_the_air() -> int:
	var count := 0
	for foot in feet:
		count += int(foot.swings)
	return count


func step(at: Vector2, velocity: Vector2, delta: float) -> void:
	var speed := velocity.length()
	var pace := clampf(inverse_lerp(PACES.x, PACES.y, speed / _bulk), 0.0, 1.0)
	var swing := lerpf(SWING.x, SWING.y, pace) * _tempo
	var ahead := velocity * lerpf(STANCE.x, STANCE.y, pace) * _tempo * 0.5
	_since_lift += delta
	for i in feet.size():
		if feet[i].swings:
			var place := at + _rests[i] + velocity * swing * (1.0 - feet[i].progress()) + ahead
			feet[i].redirect(place, _ground_at(place))
			if feet[i].swing(delta):
				foot_down.emit(feet[i])
		else:
			feet[i].rests += delta
	var way := velocity / speed if speed > 8.0 else Vector2.ZERO
	var far := maxf(ahead.length() * REACH, LOOSE * _bulk)
	_pull(at, way, far, delta)
	if _since_lift < lerpf(APART.x, APART.y, pace) * _tempo or in_the_air() > int(pace > 0.4):
		return
	var next := _most_strained(at, way, far)
	if next >= 0:
		var place := at + _rests[next] + velocity * swing + ahead
		feet[next].step_to(place, swing, lerpf(LIFT.x, LIFT.y, pace) * _bulk, _ground_at(place))
		_since_lift = 0.0


# up and down again on the same spot
func stamp(foot: HouseFoot, time: float) -> void:
	foot.step_to(foot.on_ground(), time, LIFT.y * _bulk, foot.ground)
	_since_lift = 0.0


# held up, the feet swing after what they hang from
func dangle(at: Vector2, height: float, delta: float) -> void:
	for i in feet.size():
		feet[i].dangle(Vector3(at.x + _rests[i].x * 0.8, height, at.y + _rests[i].y), exp(-(7.0 + i) * delta))
	_since_lift = 1.0
	drag = 0.0


func _ground_at(place: Vector2) -> float:
	return ground.call(place) if ground.is_valid() else 0.0


func _pull(at: Vector2, way: Vector2, far: float, delta: float) -> void:
	var worst := 0.0
	for i in feet.size():
		if not feet[i].swings:
			worst = maxf(worst, (at + _rests[i] - feet[i].on_ground()).dot(way) / far)
	drag = lerpf(drag, worst, 1.0 - exp(-14.0 * delta))


func _most_strained(at: Vector2, way: Vector2, least: float) -> int:
	var found := -1
	for i in feet.size():
		if feet[i].swings or feet[NEIGHBOURS[i].x].swings or feet[NEIGHBOURS[i].y].swings:
			continue
		var off := at + _rests[i] - feet[i].on_ground()
		var strain := off.length() if way == Vector2.ZERO else off.dot(way)
		if strain > least:
			least = strain
			found = i
	return found
