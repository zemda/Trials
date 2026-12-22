class_name AssassinLegs
extends LegSet
## two short legs: quick steps, knees up in a leap, and they reach for the ground when it comes down

const REST: PackedFloat32Array = [1.9, -1.9]
const STEPS: PackedFloat32Array = [0.0, 0.5]
const WALKS := 12.0
const FALLS := 180.0
const RISING: PackedVector2Array = [Vector2(5.0, 2.0), Vector2(2.6, 4.2)]
const FALLING: PackedVector2Array = [Vector2(5.2, 7.0), Vector2(0.4, 8.4)]

## how far in front of it they stand (px)
var ahead := 0.0

var _ways: PackedFloat32Array = [1.0, 1.0]
var _flies := false


func _init(probe: TerrainProbe, dice: RandomNumberGenerator) -> void:
	super(probe, dice, REST, STEPS, STEPS)
	stride = Vector2(22.0, 42.0)
	reach = Vector2(3.6, 5.4)
	lift = Vector2(2.4, 4.4)
	speeds = Vector2(40.0, 160.0)
	step_time = 0.1
	loose = 2.0


func start(seat: Vector2, way: float) -> void:
	_flies = false
	for i in 2:
		_stand_at(i, _place(i, seat.x, way, 0.0), seat)


func stand(seat: Vector2, turned: float, speed: float, spread: float, delta: float) -> void:
	if _flies:
		_flies = false
		for i in 2:
			_stand_at(i, feet[i].position.x, seat)
	_ways.fill(turned)
	ride()
	if absf(speed) > WALKS:
		go(seat, _ways, speed, delta)
		return
	if going:
		for i in 2:
			if feet[i].swings:
				_step_to(i, _place(i, seat.x, turned, 0.0), lift.x, 0.0, seat)
	stay(seat, _ways, spread, delta)


func fly(hips: Vector2, way: float, speed: Vector2, delta: float) -> void:
	_flies = true
	going = false
	var down := clampf(speed.y / FALLS, 0.0, 1.0)
	for i in 2:
		var to := RISING[i].lerp(FALLING[i], down)
		feet[i].hang(hips + Vector2(to.x * way, to.y), speed * delta, delta)


func _place(i: int, x: float, way: float, spread: float) -> float:
	return super(i, x + ahead * way, way, spread)
