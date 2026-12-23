class_name GaitStepper
extends RefCounted

const LOCK_RATE := 16.0
const LEAVING := 0.2
const ARRIVING := 0.65
const BRAKING := 700.0
const STOP := 14.0
const TAP := 0.02
const OVERREACH := 1.25
const WIDEST := 1.5
const SHORT_STEP := 1.5
const TOO_FAR := 2.0
const EARLY := 0.85
const FASTEST := 0.25
const SAME_SPEED := 0.01
const SAME_PLACE := 0.02
const SAME_PHASE := 0.001

var settings: GaitSettings
var feet: Array[GaitFoot] = [GaitFoot.new(), GaitFoot.new()]
var phase := 0.0
var pace := 0.0
var walking := false
var standing := true
var stance: GaitStance

var _ground: FootholdSearch
var _air := TerrainProbe.Contact.new()
var _heading := 1.0
var _speed := INF
var _stride := 1.0
var _reach := 1.0
var _share := 0.5
var _tracks := PackedFloat32Array([0.0, 0.0])
var _last_down := 0
var _floor_speed := 0.0
var _slowing := 0.0
var _taken := 0
var _higher := 0.0
var _longer := PackedFloat32Array([0.0, 0.0])


func _init(gait: GaitSettings, probe: TerrainProbe) -> void:
	settings = gait
	_ground = FootholdSearch.new(probe, gait.drop)
	stance = GaitStance.new(gait, _ground, feet)
	_vary_step()


func cycle_of(side: int) -> float:
	return fposmod(phase + 0.5 * side, 1.0)


func leg_swing(side: int) -> float:
	return cos(TAU * (cycle_of(side) + 0.06))


func sink() -> float:
	var step_at := fposmod(phase * 2.0, 1.0)
	var down := minf(2.0 * _share, 1.0)
	var run := settings.dip_run * sin(PI * step_at / down) if step_at < down \
			else -settings.rise_run * sin(PI * (step_at - down) / (1.0 - down))
	return lerpf(settings.dip_walk * cos(TAU * step_at), run, pace) - settings.tall_run * pace


func plant_all(stand: Vector2, rests: PackedFloat32Array) -> void:
	walking = false
	standing = true
	for side in 2:
		stance.put_down(side, stand.x + rests[side], stand)


func release() -> void:
	walking = false
	standing = false
	stance.settled = false
	for foot in feet:
		foot.lift_off()


func land(stand: Vector2, rests: PackedFloat32Array, velocity: float) -> void:
	if absf(velocity) > settings.walk_speed:
		var front := 0 if (feet[0].position.x - feet[1].position.x) * velocity > 0.0 else 1
		_measure(absf(velocity))
		_heading = signf(velocity)
		_lay_tracks(rests)
		walking = true
		stance.put_down(front, feet[front].position.x, stand)
		phase = _stance_at(feet[front], stand.x + _tracks[front]) - 0.5 * front
		_lift(1 - front, stand)
		return
	for side in 2:
		var rest := stand.x + rests[side]
		var spread := settings.land_spread
		stance.put_down(side, clampf(feet[side].position.x, rest - spread, rest + spread), stand)


func step(stand: Vector2, rests: PackedFloat32Array, input: MotionInput, delta: float) -> void:
	_ride_floor(delta)
	var velocity := input.velocity.x - _floor_speed
	var speed := absf(velocity)
	if absf(speed - _speed) > SAME_SPEED:
		_measure(speed)
	standing = false
	var enough := maxf(BRAKING, velocity * velocity / (2.0 * STOP))
	_slowing = _slowing + delta if -input.acceleration.x * signf(velocity) > enough else 0.0
	if _slowing > TAP:
		_brake(stand, rests, velocity, input, delta)
		return
	if speed <= settings.still_speed:
		walking = false
		standing = true
		stance.keep(stand, rests, velocity, input.velocity * delta, delta)
		return
	if not walking or signf(velocity) != _heading:
		_heading = signf(velocity)
		_set_off(stand)
	walking = true
	stance.give_up()
	_lay_tracks(rests)
	var turned := speed * delta / _stride
	phase += turned
	_keep_pace(stand, delta)
	for side in 2:
		_walk(side, stand, turned)


func _walk(side: int, stand: Vector2, turned: float) -> void:
	var foot := feet[side]
	if not foot.swings and _must_lift(side, stand.x):
		_lift(side, stand)
	if not foot.swings:
		return
	var at := cycle_of(side)
	var late := at < _share - SAME_PHASE
	var to_go := 0.0 if late else 1.0 - at
	var to := _landing(side, stand.x, to_go)
	if foot.progress < GaitFoot.AIM_UNTIL and absf(to - foot.aim) > SAME_PLACE:
		foot.redirect(_aim(to, stand))
		foot.aim = to
	elif absf(to - foot.goal.point.x) > _reach * TOO_FAR:
		_lift(side, stand)
	var middle := stand.x + _tracks[side]
	var widest := maxf(_reach * WIDEST, absf(foot.position.x - middle))
	foot.swing(minf((1.0 - foot.progress) * turned / (to_go + turned), FASTEST))
	if not foot.swings:
		return
	foot.position.x = clampf(foot.position.x, middle - widest, middle + widest)
	if late:
		phase -= at


func _must_lift(side: int, x: float) -> bool:
	var at := cycle_of(side)
	var behind := (x + _tracks[side] - feet[side].position.x) * _heading
	if behind > _reach * OVERREACH or behind > 0.0 and feet[side].taut:
		if at < _share:
			phase += _share - at
		return true
	return at >= _share and at < EARLY


func _lift(side: int, stand: Vector2) -> void:
	_taken += 1
	_vary_step()
	var height := lerpf(settings.lift_walk, settings.lift_run, pace) * (1.0 + _higher)
	feet[side].swing_to(_aim(_landing(side, stand.x, 1.0 - _share), stand), height, LEAVING, ARRIVING)


func _landing(side: int, x: float, to_go: float) -> float:
	return x + _tracks[side] + _heading * (to_go * _stride + _reach * (1.0 + _longer[side] * 0.5))


func _aim(x: float, stand: Vector2) -> TerrainProbe.Contact:
	var hold := _ground.near(x, stand)
	if hold != null and absf(hold.point.x - x) < _reach * SHORT_STEP:
		return hold
	_air.point = Vector2(x, stand.y)
	return _air


func _measure(speed: float) -> void:
	_speed = speed
	pace = settings.pace(speed)
	_stride = lerpf(settings.stride_walk, settings.stride_run, pace)
	_reach = lerpf(settings.reach_walk, settings.reach_run, pace)
	_share = 2.0 * _reach / _stride


func _set_off(stand: Vector2) -> void:
	var pushing := -1
	for side in 2:
		if feet[side].stands and (pushing < 0 or (feet[side].position.x - feet[pushing].position.x) * _heading < 0.0):
			pushing = side
	if pushing >= 0:
		phase = _stance_at(feet[pushing], stand.x) - 0.5 * pushing
	elif feet[0].swings or feet[1].swings:
		var first := int(feet[1].progress > feet[0].progress)
		phase = lerpf(_share, 1.0, minf(feet[first].progress, 1.0)) - 0.5 * first


func _keep_pace(stand: Vector2, delta: float) -> void:
	for side in 2:
		if not feet[side].stands:
			continue
		var at := cycle_of(side)
		if at < _share:
			var off := _stance_at(feet[side], stand.x + _tracks[side]) - at
			phase += clampf(off, -0.1, 0.1) * (1.0 - exp(-LOCK_RATE * delta))
			return


func _stance_at(foot: GaitFoot, x: float) -> float:
	var ahead := clampf((foot.position.x - x) * _heading / _reach, -1.0, 1.0)
	return _share * (1.0 - ahead) * 0.5


func _brake(stand: Vector2, rests: PackedFloat32Array, velocity: float, input: MotionInput, delta: float) -> void:
	if walking or signf(velocity) != _heading:
		_heading = signf(velocity)
		stance.brace = _heading * pace * (settings.brace_turn if input.steer * velocity < 0.0 else settings.brace_stop)
	walking = false
	var stop := stand.x + velocity * absf(velocity) / (2.0 * absf(input.acceleration.x))
	stance.brake(stop, stand, rests, input.velocity * delta, delta)


func _lay_tracks(rests: PackedFloat32Array) -> void:
	var behind := _heading * settings.trail_run * pace
	for side in 2:
		_tracks[side] = rests[side] * settings.track - behind


func _ride_floor(delta: float) -> void:
	var under := feet[_last_down].hold
	var was := under.point
	var by := under.follow() - was
	_floor_speed = by.x / delta
	for side in 2:
		feet[side].ride(by)
		if feet[side].stands:
			_last_down = side


func _vary_step() -> void:
	_higher = _vary(1)
	_longer[0] = _vary(2)
	_longer[1] = _vary(3)


func _vary(salt: int) -> float:
	return (rand_from_seed(_taken * 8 + salt)[0] / 4294967295.0 * 2.0 - 1.0) * settings.variation
