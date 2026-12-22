class_name HouseFoot
extends RefCounted

# share of a step that goes straight down
const STAMP := 0.22

var at := Vector3.ZERO
# how high the ground is where it stood last
var ground := 0.0
var swings := false
var rests := HousePose.LONG_AGO

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _ground_from := 0.0
var _ground_to := 0.0
var _height := 0.0
var _began := 0.0
var _time := 1.0
var _gone := 0.0


func stand(place: Vector2, on := 0.0) -> void:
	at = Vector3(place.x, on, place.y)
	ground = on
	swings = false
	rests = HousePose.LONG_AGO


func on_ground() -> Vector2:
	return Vector2(at.x, at.z)


# also in the middle of a step, it comes down from where it hangs
func step_to(place: Vector2, time: float, height: float, on := 0.0) -> void:
	_from = on_ground()
	_began = at.y - ground if swings else 0.0
	_to = place
	_ground_from = ground if swings else at.y
	_ground_to = on
	_time = time
	_height = height
	_gone = 0.0
	swings = true


func redirect(place: Vector2, on := 0.0) -> void:
	if _gone < 0.6:
		_to = place
		_ground_to = on


func lands_at() -> Vector2:
	return _to


# nothing to stand on
func dangle(place: Vector3, keep: float) -> void:
	at = place.lerp(at, keep)
	ground = at.y - 40.0
	swings = false
	rests = HousePose.LONG_AGO


func progress() -> float:
	return _gone if swings else 1.0


# true in the tick it lands
func swing(delta: float) -> bool:
	_gone = minf(_gone + delta / _time, 1.0)
	if _gone >= 1.0:
		stand(_to, _ground_to)
		rests = 0.0
		return true
	var along := smoothstep(0.0, 1.0 - STAMP, _gone)
	var rise := sin(PI * 0.5 * minf(_gone / 0.45, 1.0))
	var fall := smoothstep(1.0 - STAMP * 1.6, 1.0, _gone)
	var place := _from.lerp(_to, along)
	ground = lerpf(_ground_from, _ground_to, smoothstep(0.0, 0.5, _gone) if _ground_to > _ground_from else smoothstep(0.5, 1.0, _gone))
	at = Vector3(place.x, ground + maxf(_height * rise, _began) * (1.0 - fall * fall), place.y)
	return false
