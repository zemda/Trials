class_name HouseHeave
extends RefCounted

signal woke

const HIGH := 96.0
# down, there, up again
const DUCK := Vector3(0.35, 1.0, 0.9)
const LEAP := 1.2
const UNDER := 340.0
const DROWNS := 0.9
const WAKE := 1.6

# px over where it walks
var value := 0.0

var _ducks := INF
var _leaps := INF
var _drowns := INF
var _asleep := false
# it has lain down and no ring wakes it
var _for_good := false
# s since it was woken or lay down
var _turned := INF


func reset(asleep := false) -> void:
	_ducks = INF
	_leaps = INF
	_drowns = INF
	_asleep = asleep
	_for_good = false
	_turned = INF
	value = -HIGH if asleep else 0.0


# how far its sleep holds it down
func kneels() -> float:
	if _asleep:
		return smoothstep(0.0, DUCK.x, _turned)
	return 1.0 - smoothstep(0.0, WAKE, _turned)


# 1 asleep with dead windows, lain down for good they go out with the flare
func dark() -> float:
	return 0.0 if _for_good else kneels()


func wake() -> void:
	_asleep = false
	_turned = 0.0
	woke.emit()


func sleeps() -> bool:
	return _asleep


func stays_down() -> bool:
	return _for_good


# asleep or still getting up
func holds_still() -> bool:
	return not _for_good and (_asleep or _turned < WAKE)


# nothing more to come
func is_still() -> bool:
	var settled := _turned >= (DUCK.x if _asleep else WAKE)
	var drowning := _drowns != INF and not is_drowned()
	return settled and not drowning and _ducks > DUCK.x + DUCK.y + DUCK.z and _leaps > LEAP


# again while it is down keeps it there
func duck() -> bool:
	var falls := _ducks >= DUCK.x + DUCK.y
	if _ducks > DUCK.x:
		_ducks = 0.0 if falls else DUCK.x
	return falls


func kneel() -> void:
	if _for_good:
		return
	if not _asleep:
		_turned = 0.0
	_asleep = true
	_for_good = true


func leap() -> void:
	if _leaps > LEAP:
		_leaps = 0.0


func drown() -> bool:
	if _drowns != INF:
		return false
	_drowns = 0.0
	return true


func is_drowned() -> bool:
	return _drowns >= DROWNS and _drowns != INF


func step(delta: float) -> void:
	_ducks += delta
	_leaps += delta
	_drowns += delta
	_turned += delta
	var down := smoothstep(0.0, DUCK.x, _ducks) - smoothstep(0.0, DUCK.z, _ducks - DUCK.x - DUCK.y)
	var up := sin(PI * _leaps / LEAP) if _leaps < LEAP else 0.0
	value = HIGH * (up - maxf(down, kneels()))
	if _drowns != INF:
		value -= UNDER * pow(minf(_drowns / DROWNS, 1.0), 1.6)
