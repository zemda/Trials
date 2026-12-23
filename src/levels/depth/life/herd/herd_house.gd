class_name HerdHouse
extends RefCounted

const TROT := 150.0
const GATHERS := 170.0
const PATIENCE := 1.4
const NEAR := 6.0
# share of the way to a bell it leaves to the others
const APART := 0.4

var pose := HousePose.new()
var painter := HousePainter.new()
var heave := HouseHeave.new()
var is_seen := true
# s it has been up, 0 asleep
var awake_for := 100.0

# none when it is too far away for its steps
var _gait: HouseGait
var _start := Vector2.ZERO
var _bob := 0.0
var _pace := 0.0
# px the land under it has run, and how fast
var _ran := 0.0
var _land_pace := 0.0
# px it lies deeper in the ground
var _deep := 0.0
var _goal := NAN
var _waits := 0.0


func _init(build: HouseBuild, water: float, at: Vector2, pace: float, distant: bool) -> void:
	painter.build = build
	painter.water = water
	pose.at = at
	_start = at
	_pace = pace
	if not distant:
		_gait = HouseGait.new(build.hips, build.depth, build.bulk)


func reset(asleep: bool) -> void:
	heave.reset(asleep)
	awake_for = 0.0 if asleep else 100.0
	_goal = NAN
	pose.flare = 0.0
	if asleep:
		pose.at = _start
		_pace = 0.0
		come_into_view()


func runs(ran: float, land_pace: float) -> void:
	_ran = ran
	_land_pace = land_pace


func lies(deep: float) -> void:
	_deep = deep
	pose.sink = _bob - heave.value + deep
	if _gait != null:
		pose.take_feet(_gait, _ran, -deep)


# away is the way to the bell, called when it has to go there
func hear(away: float, called: bool) -> void:
	pose.flare = 1.0
	if heave.sleeps():
		heave.wake()
	elif called:
		_goal = pose.at.x + away * (1.0 - APART)
		_waits = PATIENCE


func walk(stroll: float, delta: float) -> void:
	_pace = move_toward(_pace, _wanted(stroll, delta), GATHERS * delta)
	pose.at.x += _pace * delta
	heave.step(delta)
	if not heave.holds_still():
		awake_for += delta
	if not is_seen:
		return
	if _gait != null:
		_gait.step(pose.at + Vector2(_ran, 0.0), Vector2(_pace + _land_pace, 0.0), delta)
		_bob = lerpf(_bob, 3.0 * _gait.in_the_air(), 1.0 - exp(-6.0 * delta))
		pose.take_feet(_gait, _ran, -_deep)
	pose.sink = _bob - heave.value + _deep
	pose.dark = heave.dark()
	pose.flare *= exp(-WalkingHouse.CALM * delta)


func come_into_view() -> void:
	if _gait != null:
		_gait.plant(pose.at + Vector2(_ran, 0.0))


func _wanted(stroll: float, delta: float) -> float:
	if heave.holds_still():
		return 0.0
	if is_nan(_goal):
		return stroll
	var way := _goal - pose.at.x
	if absf(way) > NEAR:
		return signf(way) * minf(TROT, sqrt(2.0 * GATHERS * absf(way)))
	_waits -= delta
	if _waits <= 0.0:
		_goal = NAN
	return 0.0
