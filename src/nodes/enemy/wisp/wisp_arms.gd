class_name WispArms
extends RefCounted

const ARMS := 5
const LINKS := 5
const LONG: PackedFloat32Array = [2.7, 2.7, 2.3, 2.3, 3.0]
const SEATS: PackedFloat32Array = [-3.4, 3.4, -6.8, 6.8, 0.0]
const KEEPS := 0.9
const SINKS := 420.0
const FALLS := 1200.0
const SWAYS := 240.0
const BEATS := Vector2(1.6, 3.4)
const LATER := 1.05
const APART := Vector2(1.0, 0.16)
const OPENS := 7.0
const TRAILS := Vector2(0.8, 0.3)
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


func hang(rim: Transform2D, room: WispRoom) -> void:
	for arm in ARMS:
		for link in LINKS + 1:
			at[arm * (LINKS + 1) + link] = (rim * Vector2(SEATS[arm], 0.0) + Vector2(0.0, link * LONG[arm])).clamp(room.low, room.high)
	_was = at.duplicate()


func slow(share: float) -> void:
	for i in at.size():
		_was[i] = at[i].lerp(_was[i], share)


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
