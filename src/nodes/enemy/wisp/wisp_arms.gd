class_name WispArms
extends RefCounted
## they hang in water that is not there: it carries them, brakes them and lets them sink

const ARMS := 5
const LINKS := 5
## a link of each (px)
const LONG: PackedFloat32Array = [2.7, 2.7, 2.3, 2.3, 3.0]
## where each hangs from the rim, seen from its middle (px)
const SEATS: PackedFloat32Array = [-3.4, 3.4, -6.8, 6.8, 0.0]
## share of its speed a point keeps in a tick
const KEEPS := 0.9
## how they sink where the water carries them, and how they fall when it is gone (px/s²)
const SINKS := 420.0
const FALLS := 1200.0
## a wave runs down each of them (px/s², how fast, and how much later each link has it)
const SWAYS := 240.0
const BEATS := Vector2(1.6, 3.4)
const LATER := 1.05
## how far apart they are when they hang and when they are folded, share of their seats
const APART := Vector2(1.0, 0.16)
## how they spread (px/s² for each px of a seat)
const OPENS := 7.0
## share of its way back behind the rim a point goes in a tick, held and slack
const TRAILS := Vector2(0.8, 0.3)
## share of its way to lie along a floor it goes in a tick, and how much of its length that takes
const SLIDES := 0.2
const LOOSE := 0.62

var at := PackedVector2Array()

var _was := PackedVector2Array()
var _beats := PackedFloat32Array()
var _time := 0.0


func _init(dice: RandomNumberGenerator) -> void:
	at.resize(ARMS * (LINKS + 1))
	_was.resize(at.size())
	_time = dice.randf_range(0.0, 60.0)
	for arm in ARMS:
		_beats.append(dice.randf_range(BEATS.x, BEATS.y))


## straight down from the rim
func hang(rim: Transform2D, room: WispRoom) -> void:
	for arm in ARMS:
		for link in LINKS + 1:
			at[arm * (LINKS + 1) + link] = (rim * Vector2(SEATS[arm], 0.0) + Vector2(0.0, link * LONG[arm])).clamp(room.low, room.high)
	_was = at.duplicate()


## they go on with that share of their speed
func slow(share: float) -> void:
	for i in at.size():
		_was[i] = at[i].lerp(_was[i], share)


## x of the rim goes along it, y away from the bell. folds pulls them straight and together
func step(rim: Transform2D, room: WispRoom, folds: float, sinks: float, delta: float) -> void:
	_time += delta
	var side := rim.x.normalized()
	var back := rim.y.normalized()
	var apart := lerpf(APART.x, APART.y, minf(folds * 4.0, 1.0))
	var free := delta * delta * (1.0 - folds)
	var wave := side * (SWAYS * free)
	var trails := TRAILS.x if folds > 0.0 else TRAILS.y
	var ground := room.high.y - 0.1
	for arm in ARMS:
		var seat := SEATS[arm]
		var long := LONG[arm]
		var i := arm * (LINKS + 1)
		var before := rim * Vector2(seat, 0.0)
		var fold := rim.origin + side * seat * apart
		var pull := (Vector2(0.0, sinks) + side * (seat * OPENS)) * free
		var beat := _time * _beats[arm]
		var out := signf(seat) if seat != 0.0 else signf(_beats[arm] - (BEATS.x + BEATS.y) * 0.5)
		at[i] = before
		for link in LINKS:
			i += 1
			fold += back * long
			beat -= LATER
			var here := at[i]
			var to := (here + (here - _was[i]) * KEEPS + pull + wave * sin(beat)).lerp(fold, folds)
			to += back * (maxf((rim.origin - to).dot(back), 0.0) * trails)
			to = before + (to - before).limit_length(long)
			if to.y > ground:
				to.x = lerpf(to.x, before.x + out * long * LOOSE, SLIDES)
			to = to.clamp(room.low, room.high)
			_was[i] = here
			at[i] = to
			before = to
