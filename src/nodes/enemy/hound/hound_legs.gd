class_name HoundLegs
extends LegSet
## its feet: they gallop and brake, reach for a landing, and run a little while it sleeps

const REST: PackedFloat32Array = [3.6, -11.5, 0.6, -14.5]
const LIES: PackedFloat32Array = [13.0, -3.0, 9.5, -6.5]
const WALK: PackedFloat32Array = [0.25, 0.0, 0.75, 0.5]
## slower than this it stands (px/s)
const WALKS := 12.0
## a fall as fast as this has the legs stretched for the ground (px/s)
const FALLS := 260.0
## from the shoulder and the hip: behind in a jump, drawn up, ready for the ground
const FORE_UP := Vector2(2.0, 6.5)
const FORE_DOWN := Vector2(6.5, 9.0)
const HIND_BACK := Vector2(-9.5, 7.0)
const HIND_DOWN := Vector2(3.0, 9.0)
const FORE_STRIKE := Vector2(8.0, 6.5)
const HIND_STRIKE := Vector2(-12.0, 3.5)

var _room: HoundRoom
var _ways: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0]
var _flies := false


func _init(probe: TerrainProbe, dice: RandomNumberGenerator, sheet: HoundSheet, room: HoundRoom) -> void:
	super(probe, dice, REST, WALK, sheet.gallop)
	_room = room
	stride = sheet.stride
	lift = sheet.lift
	reach = Vector2(5.0, 9.0)
	speeds = Vector2(60.0, 260.0)
	step_time = 0.1


func lie(seat: Vector2, way: float) -> void:
	for i in 4:
		drag(i, seat.x + LIES[i] * way, 0.0, seat)


## it runs in its sleep, so far and so high
func dream(seat: Vector2, way: float, beat: float, strong: float) -> void:
	for i in 4:
		var turn := beat + i * 1.7
		drag(i, seat.x + (LIES[i] + 1.6 * strong * cos(turn)) * way, maxf(1.6 * strong * sin(turn), 0.0), seat)


## turned is how far its chest and its hips look to the right
func stand(seat: Vector2, turned: Vector2, speed: float, moment: Moment, delta: float) -> void:
	if _flies:
		_land(seat)
	for i in 4:
		_ways[i] = turned.x if i % 2 == 0 else turned.y
	if absf(speed) > WALKS:
		go(seat, _ways, speed, delta)
		return
	if going:
		_break_off(seat)
	stay(seat, _ways, moment.spread, delta)


## the fore feet are held against it, the hind ones come up under it
func brake(seat: Vector2, way: float, up: float) -> void:
	_flies = false
	going = false
	for i in 4:
		var fore := i % 2 == 0
		drag(i, seat.x + (REST[i] + (6.5 if fore else 4.0 + 3.0 * up)) * way, 0.0 if fore else 5.0 * up, seat)


func fly(chest: Vector2, hips: Vector2, way: float, speed: Vector2, strikes: bool, delta: float) -> void:
	_flies = true
	going = false
	var down := clampf(speed.y / FALLS * 0.5 + 0.5, 0.0, 1.0)
	for i in 4:
		var fore := i % 2 == 0
		var from := chest if fore else hips
		var to := FORE_UP.lerp(FORE_DOWN, down) if fore else HIND_BACK.lerp(HIND_DOWN, down * down)
		if strikes:
			to = FORE_STRIKE if fore else HIND_STRIKE
		to.x += 2.0 if i < 2 else 0.0
		feet[i].hang(from + Vector2(to.x * way, to.y), speed * delta, delta)


## a foot on its way to the next stride comes down under it
func _break_off(seat: Vector2) -> void:
	for i in 4:
		if feet[i].swings:
			_step_to(i, _place(i, seat.x, _ways[i], 0.0), lift.x, 0.0, seat)


## the hind feet take the edge behind it
func _place(i: int, x: float, way: float, spread: float) -> float:
	return _before_wall(x + maxf(_rest[i] + signf(_rest[i]) * spread, TOE - _room.ledge) * way, x)


func _before_wall(x: float, _from: float) -> float:
	return clampf(x, _room.walls.x + TOE, _room.walls.y - TOE)


func _land(seat: Vector2) -> void:
	_flies = false
	for i in 4:
		_stand_at(i, feet[i].position.x, seat)
