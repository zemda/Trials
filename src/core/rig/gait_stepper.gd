extends RefCounted
## Plants feet on the ground under moving hips and steps them in turn. Distance travelled drives the cadence so a planted
## foot never slides; a foot out of reach steps at once, a foot over a drop searches back for the edge.

const Probe := preload("res://core/rig/terrain_probe.gd")
const Settings := preload("res://core/rig/gait_settings.gd")

const MIN_SWING := 0.05
const MAX_SWING := 0.22
const EDGE_SEARCH := 3
const EDGE_STEP := 3.0
const AIM_UNTIL := 0.5


class Foot:
	var position := Vector2.ZERO
	var normal := Vector2.UP
	var planted := false
	var contact: Probe.Contact = null
	var swinging := false
	var from := Vector2.ZERO
	var target: Probe.Contact = null
	var time := 0.0
	var duration := 0.1
	var height := 2.0
	var aiming := false

	func progress() -> float:
		return clampf(time / duration, 0.0, 1.0)


var settings: Settings
var probe: Probe
var feet: Array[Foot] = []
## Cycle position, one unit per full stride of both feet.
var phase := 0.0
## Feet that touched down in the last step().
var landed := 0

var _stride := 1.0
var _contact := 0.5


func _init(gait: Settings, terrain: Probe, count := 2) -> void:
	settings = gait
	probe = terrain
	for i in count:
		feet.append(Foot.new())


func home(i: int, hip: Vector2, facing: float) -> Vector2:
	return hip + Vector2(settings.stance[i] * facing, 0.0)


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


func land(hips: PackedVector2Array, facing: float) -> void:
	landed = 0
	for i in feet.size():
		var foot := feet[i]
		var home_x := home(i, hips[i], facing).x
		var hold := _foothold(clampf(foot.position.x, home_x - settings.land_spread, home_x + settings.land_spread), hips[i])
		if hold == null:
			hold = _foothold(home(i, hips[i], facing).x, hips[i])
		if hold != null:
			_plant(foot, hold)
			landed += 1
	phase = _contact * 0.5


func any_swinging() -> bool:
	for foot in feet:
		if foot.swinging:
			return true
	return false


func step(hips: PackedVector2Array, velocity: Vector2, facing: float, delta: float) -> void:
	landed = 0
	var speed := absf(velocity.x)
	var ratio := settings.speed_ratio(speed)
	_stride = lerpf(settings.stride_walk, settings.stride_run, ratio)
	_contact = lerpf(settings.contact_walk, settings.contact_run, ratio)
	var moving := speed > settings.still_speed
	var heading := signf(velocity.x) if moving else facing
	if moving:
		phase += speed * delta / _stride
	for i in feet.size():
		var foot := feet[i]
		if foot.swinging:
			_advance(foot, hips[i], velocity, heading, delta)
		elif foot.planted:
			foot.position = foot.contact.follow()
	var reach := settings.leg_length() * 0.98
	var height := lerpf(settings.step_height_walk, settings.step_height_run, ratio)
	for i in feet.size():
		var foot := feet[i]
		if foot.swinging:
			continue
		var out_of_reach := not foot.planted or foot.position.distance_to(hips[i]) > reach
		var behind := (foot.position.x - hips[i].x) * heading < -1.0
		if out_of_reach or (moving and _in_swing_window(i) and behind):
			_lift(foot, hips[i], velocity, heading, _swing_time(i, speed), height)
	if not moving:
		_settle(hips, facing)


func _in_swing_window(i: int) -> bool:
	return fposmod(phase + 0.5 * i, 1.0) >= _contact


func _swing_time(i: int, speed: float) -> float:
	if speed <= settings.still_speed:
		return settings.settle_time
	var left := minf(1.0 - fposmod(phase + 0.5 * i, 1.0), 1.0 - _contact)
	return clampf(left * _stride / speed, MIN_SWING, MAX_SWING)


func _settle(hips: PackedVector2Array, facing: float) -> void:
	if any_swinging():
		return
	var worst := -1
	var worst_error := settings.settle_tolerance
	for i in feet.size():
		var error := absf(feet[i].position.x - home(i, hips[i], facing).x)
		if error > worst_error:
			worst = i
			worst_error = error
	if worst < 0:
		return
	var hold := _foothold(home(worst, hips[worst], facing).x, hips[worst])
	if hold != null:
		_start(feet[worst], hold, settings.settle_time, settings.step_height_walk * 0.7, false)


func _lift(foot: Foot, hip: Vector2, velocity: Vector2, heading: float, duration: float, height: float) -> void:
	var hold := _foothold(_landing_x(hip, velocity, heading, duration), hip)
	if hold == null:
		_dangle(foot, hip)
		return
	_start(foot, hold, duration, height, true)


func _landing_x(hip: Vector2, velocity: Vector2, heading: float, duration: float) -> float:
	return hip.x + velocity.x * duration + heading * _contact * _stride * 0.5


func _start(foot: Foot, hold: Probe.Contact, duration: float, height: float, aiming: bool) -> void:
	foot.from = foot.position
	foot.target = hold
	foot.time = 0.0
	foot.duration = duration
	foot.height = height
	foot.aiming = aiming
	foot.swinging = true
	foot.planted = false
	foot.contact = null


func _advance(foot: Foot, hip: Vector2, velocity: Vector2, heading: float, delta: float) -> void:
	foot.time += delta
	var t := foot.progress()
	if foot.aiming and t < AIM_UNTIL:
		var hold := _foothold(_landing_x(hip, velocity, heading, foot.duration - foot.time), hip)
		if hold != null:
			foot.target = hold
	var to := foot.target.follow()
	if t >= 1.0:
		_plant(foot, foot.target)
		landed += 1
		return
	var eased := t * t * (3.0 - 2.0 * t)
	var up := (foot.target.normal + Vector2.UP).normalized()
	foot.position = foot.from.lerp(to, eased) + up * sin(t * PI) * foot.height
	foot.normal = foot.normal.slerp(foot.target.normal, eased)


func _plant(foot: Foot, hold: Probe.Contact) -> void:
	foot.contact = hold
	foot.position = hold.point
	foot.normal = hold.normal
	foot.planted = true
	foot.swinging = false


func _dangle(foot: Foot, hip: Vector2) -> void:
	foot.planted = false
	foot.swinging = false
	foot.contact = null
	foot.position = hip + Vector2(0.0, settings.leg_length() * 0.9)
	foot.normal = Vector2.UP


## The ground under x, or the edge nearest to it on the hip's side when x is over a drop.
func _foothold(x: float, hip: Vector2) -> Probe.Contact:
	var toward := signf(hip.x - x)
	for n in EDGE_SEARCH + 1:
		var at := x + toward * EDGE_STEP * n
		if n > 0 and (at - hip.x) * toward > 0.0:
			at = hip.x
		var hit := probe.cast(Vector2(at, hip.y - 6.0), Vector2(at, hip.y + settings.probe_depth))
		if hit != null and hit.normal.y < -0.5 and hit.point.distance_to(hip) <= settings.leg_length():
			return hit
		if at == hip.x:
			break
	return null
