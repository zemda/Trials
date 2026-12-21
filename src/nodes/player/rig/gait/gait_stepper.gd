class_name GaitStepper
extends RefCounted
## Plants feet on the ground under moving hips. A cycle counts the distance travelled: each foot stays planted for the
## first share of its cycle and swings in an arc to a spot ahead of its hip for the rest, the two feet half a cycle
## apart. The share shrinks with speed, so a run has both feet off the ground between steps. Standing still, the feet
## only settle back under the hips. A foot over a drop searches back for the edge, with no ground in reach it hangs.


const EDGE_SEARCH := 3
const EDGE_STEP := 3.0
const AIM_UNTIL := 0.5
const LATEST_LIFT := 0.9


class Foot:
	var position := Vector2.ZERO
	var normal := Vector2.UP
	var planted := false
	var contact: TerrainProbe.Contact = null
	var swinging := false
	## Lift-off point, from the hip, so the foot swings along with the body.
	var from := Vector2.ZERO
	var target: TerrainProbe.Contact = null
	var height := 2.0
	## Swings timed in seconds settle a standing foot, the others follow the cycle from where it was at lift-off.
	var timed := false
	var time := 0.0
	var duration := 0.1
	var lifted_at := 0.0


var settings: GaitSettings
var probe: TerrainProbe
var feet: Array[Foot] = []
## Cycle position, one unit per full stride of both feet.
var phase := 0.0

var _stride := 1.0
var _share := 0.5
var _height := 2.0


func _init(gait: GaitSettings, terrain: TerrainProbe, count := 2) -> void:
	settings = gait
	probe = terrain
	for i in count:
		feet.append(Foot.new())


func home(i: int, hip: Vector2, facing: float) -> Vector2:
	return hip + Vector2(settings.stance[i] * facing, 0.0)


## Where foot i is in its cycle, 0 at touch-down.
func cycle_of(i: int) -> float:
	return fposmod(phase + 0.5 * i, 1.0)


## Where foot i is along its step: 1 a half step ahead of its hip, -1 a half step behind.
func step_offset(i: int) -> float:
	var at := cycle_of(i)
	if at < _share:
		return 1.0 - 2.0 * at / _share
	var swung := (at - _share) / (1.0 - _share)
	return -1.0 + 2.0 * swung * swung * (3.0 - 2.0 * swung)


## How hard the feet push into the ground, 0 with both in the air or standing, 1 in the middle of a footfall.
func footfall() -> float:
	var most := 0.0
	for i in feet.size():
		var at := cycle_of(i)
		if feet[i].planted and at < _share:
			most = maxf(most, sin(PI * at / _share))
	return most


func plant_all(hips: PackedVector2Array, facing: float) -> void:
	for i in feet.size():
		var hold := _foothold(home(i, hips[i], facing).x, hips[i])
		if hold != null:
			_plant(feet[i], hold)
		else:
			_dangle(feet[i], hips[i])


## Feet leave the ground; whoever owns them moves them until land().
func release() -> void:
	for foot in feet:
		foot.planted = false
		foot.swinging = false
		foot.contact = null


## The foot in front starts its cycle on the ground, so the first step comes from the one behind.
func land(hips: PackedVector2Array, facing: float) -> void:
	var front := 0
	for i in feet.size():
		var foot := feet[i]
		var home_x := home(i, hips[i], facing).x
		var hold := _foothold(clampf(foot.position.x, home_x - settings.land_spread, home_x + settings.land_spread), hips[i])
		if hold == null:
			hold = _foothold(home_x, hips[i])
		if hold != null:
			_plant(foot, hold)
		if (foot.position.x - feet[front].position.x) * facing > 0.0:
			front = i
	phase = -0.5 * front


## Turning round hands each foot to the other hip, the cycle moves with it.
func swap() -> void:
	feet.reverse()
	phase += 0.5


func step(hips: PackedVector2Array, velocity: Vector2, facing: float, delta: float) -> void:
	var speed := absf(velocity.x)
	var ratio := settings.speed_ratio(speed)
	_stride = lerpf(settings.stride_walk, settings.stride_run, ratio)
	_share = clampf(2.0 * settings.step_reach / _stride, settings.min_share, settings.max_share)
	_height = lerpf(settings.step_height_walk, settings.step_height_run, ratio)
	var moving := speed > settings.still_speed
	var heading := signf(velocity.x) if moving else facing
	if moving:
		phase += speed * delta / _stride
	for i in feet.size():
		var foot := feet[i]
		if foot.planted:
			foot.position = foot.contact.follow()
		elif not foot.swinging:
			_dangle(foot, hips[i])
		if moving:
			_cycle(i, hips[i], velocity, heading)
		elif foot.swinging and not foot.timed:
			_time_swing(foot, _swing_progress(i, foot))
		if foot.swinging:
			_advance(i, foot, hips[i], velocity, heading, delta)
	if not moving:
		_settle(hips, facing)


func _cycle(i: int, hip: Vector2, velocity: Vector2, heading: float) -> void:
	var foot := feet[i]
	var at := cycle_of(i)
	if at >= _share:
		if foot.planted and at < LATEST_LIFT:
			_lift(foot, hip, velocity, heading, at)
		return
	if foot.planted and foot.position.distance_to(hip) > settings.reach:
		var then := hip + velocity.slide(foot.normal) * settings.settle_time
		var later := minf(at + absf(velocity.x) * settings.settle_time / _stride, _share)
		var hold := _foothold(_stance_x(then, heading, later), then)
		if hold != null:
			_start(foot, hip, hold, settings.settle_time, _height, true)
	elif not foot.planted and not foot.swinging:
		var hold := _foothold(_stance_x(hip, heading, at), hip)
		if hold != null:
			_plant(foot, hold)


## Where a planted foot at this point of its stance sits, so it travels from a half step ahead to a half step behind.
func _stance_x(hip: Vector2, heading: float, at: float) -> float:
	return hip.x + heading * _half_step() * (1.0 - 2.0 * at / _share)


func _half_step() -> float:
	return _stride * _share * 0.5


func _lift(foot: Foot, hip: Vector2, velocity: Vector2, heading: float, at: float) -> void:
	var hold := _landing(hip, velocity.slide(foot.normal), heading, at)
	if hold == null:
		_dangle(foot, hip)
		return
	_start(foot, hip, hold, 0.0, _height, false)
	foot.lifted_at = (at - _share) / (1.0 - _share)


## The foothold a half step ahead of where the hip will be when the swing that is at this point of the cycle ends,
## velocity running along the ground the foot left.
func _landing(hip: Vector2, velocity: Vector2, heading: float, at: float) -> TerrainProbe.Contact:
	var left := (1.0 - at) * _stride / maxf(absf(velocity.x), 1.0)
	var then := hip + velocity * left
	return _foothold(then.x + heading * _half_step(), then)


func _swing_progress(i: int, foot: Foot) -> float:
	if foot.timed:
		return clampf(foot.time / foot.duration, 0.0, 1.0)
	var at := cycle_of(i)
	if at < _share:
		return 1.0
	var swung := (at - _share) / (1.0 - _share)
	return clampf((swung - foot.lifted_at) / (1.0 - foot.lifted_at), 0.0, 1.0)


func _time_swing(foot: Foot, progress: float) -> void:
	foot.timed = true
	foot.duration = settings.settle_time
	foot.time = progress * foot.duration


func _advance(i: int, foot: Foot, hip: Vector2, velocity: Vector2, heading: float, delta: float) -> void:
	foot.time += delta
	var t := _swing_progress(i, foot)
	if not foot.timed and t < AIM_UNTIL:
		var hold := _landing(hip, velocity.slide(foot.normal), heading, cycle_of(i))
		if hold != null:
			foot.target = hold
	var to := foot.target.follow()
	if t >= 1.0:
		_plant(foot, foot.target)
		return
	var eased := t * t * (3.0 - 2.0 * t)
	var up := (foot.target.normal + Vector2.UP).normalized()
	foot.position = (hip + foot.from).lerp(to, eased) + up * sin(t * PI) * foot.height
	foot.normal = foot.normal.slerp(foot.target.normal, eased)


func _settle(hips: PackedVector2Array, facing: float) -> void:
	for foot in feet:
		if foot.swinging:
			return
	var worst := -1
	var worst_error := settings.settle_tolerance
	for i in feet.size():
		var error := absf(feet[i].position.x - home(i, hips[i], facing).x)
		if error > worst_error or not feet[i].planted or not _reaches(feet[i].position, hips[i]):
			worst = i
			worst_error = error
	if worst < 0:
		return
	var hold := _foothold(home(worst, hips[worst], facing).x, hips[worst])
	if hold != null:
		_start(feet[worst], hips[worst], hold, settings.settle_time, settings.step_height_walk, true)
	elif feet[worst].planted:
		_dangle(feet[worst], hips[worst])


func _start(foot: Foot, hip: Vector2, hold: TerrainProbe.Contact, duration: float, height: float, timed: bool) -> void:
	foot.from = foot.position - hip
	foot.target = hold
	foot.time = 0.0
	foot.duration = duration
	foot.height = height
	foot.timed = timed
	foot.swinging = true
	foot.planted = false
	foot.contact = null


func _plant(foot: Foot, hold: TerrainProbe.Contact) -> void:
	foot.contact = hold
	foot.position = hold.point
	foot.normal = hold.normal
	foot.planted = true
	foot.swinging = false


func _dangle(foot: Foot, hip: Vector2) -> void:
	foot.planted = false
	foot.swinging = false
	foot.contact = null
	foot.position = hip + Vector2(0.0, settings.hang)
	foot.normal = Vector2.UP


func _reaches(foot: Vector2, hip: Vector2) -> bool:
	return foot.y - hip.y <= settings.drop and foot.distance_to(hip) <= settings.leg_length()


## The ground under x, or the edge nearest to it on the hip's side when x is over a drop.
func _foothold(x: float, hip: Vector2) -> TerrainProbe.Contact:
	var toward := signf(hip.x - x)
	for n in EDGE_SEARCH + 1:
		var at := x + toward * EDGE_STEP * n
		if n > 0 and (at - hip.x) * toward > 0.0:
			at = hip.x
		var hit := probe.cast(Vector2(at, hip.y - 6.0), Vector2(at, hip.y + settings.drop))
		if hit != null and hit.normal.y < -0.5 and _reaches(hit.point, hip):
			return hit
		if at == hip.x:
			break
	return null
