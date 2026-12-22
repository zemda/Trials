class_name SpitterLegs
extends LegSet
## its two feet, one is always on the ground while it stands

const REST: PackedFloat32Array = [-0.6, -8.4]
const BEATS: PackedFloat32Array = [0.0, 0.5]
## slower than this it stands (px/s)
const WALKS := 14.0
## from the hips in a jump, trailing behind and stretched for the ground
const DRAWN := Vector2(-9.0, 15.0)
const STRETCHED := Vector2(7.0, 20.0)
const FALLS := 260.0

var _ways: PackedFloat32Array = [1.0, 1.0]
var _flies := false


func _init(probe: TerrainProbe, dice: RandomNumberGenerator) -> void:
	super(probe, dice, REST, BEATS, BEATS)
	stride = Vector2(24.0, 42.0)
	reach = Vector2(6.5, 8.5)
	lift = Vector2(2.6, 5.0)
	speeds = Vector2(40.0, 160.0)
	step_time = 0.1
	loose = 2.4


func stand(seat: Vector2, turned: float, speed: float, spread: float, delta: float) -> void:
	if _flies:
		_flies = false
		for i in 2:
			_stand_at(i, feet[i].position.x, seat)
	_ways.fill(turned)
	if absf(speed) > WALKS:
		go(seat, _ways, speed, delta)
		return
	if going:
		going = false
		for i in 2:
			if feet[i].swings:
				_step_to(i, _place(i, seat.x, turned, spread), lift.x, 0.0, seat)
	if feet[0].swings or feet[1].swings:
		for foot in feet:
			if foot.swings:
				foot.swing(delta / step_time)
		return
	stay(seat, _ways, spread, delta)


func fly(hips: Vector2, way: float, speed: Vector2, delta: float) -> void:
	_flies = true
	going = false
	var down := clampf(speed.y / FALLS * 0.5 + 0.5, 0.0, 1.0)
	for i in 2:
		var to := DRAWN.lerp(STRETCHED, down * down) + Vector2(4.0 * i - 2.0, 0.0)
		feet[i].hang(hips + Vector2(to.x * way, to.y), speed * delta, delta)
