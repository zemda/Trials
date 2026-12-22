class_name RamLegs
extends LegSet
## its feet: they walk and run, scrape twice before it runs, brake

const REST: PackedFloat32Array = [13.0, -9.0, 8.5, -14.5]
const WALK: PackedFloat32Array = [0.25, 0.0, 0.75, 0.5]
const GALLOP: PackedFloat32Array = [0.52, 0.0, 0.64, 0.12]
const DEAD: PackedFloat32Array = [23.0, -21.0, 17.0, -27.0]
## slower than this it stands (px/s)
const WALKS := 12.0

var _crumbs: Crumbs
var _ways: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0]
var _tick := 0


func _init(probe: TerrainProbe, dice: RandomNumberGenerator, crumbs: Crumbs) -> void:
	super(probe, dice, REST, WALK, GALLOP)
	_crumbs = crumbs


## turned is how far its chest and its rump look to the right
func stand(now: CreatureInput, turned: Vector2, speed: float, moment: Moment, delta: float) -> void:
	_tick += 1
	ride()
	speed -= carried / delta
	var way := now.facing
	if now.state == &"SKID" and absf(speed) > 20.0:
		for i in 4:
			drag(i, now.place.x + (REST[i] + (9.0 if i % 2 == 0 else 5.0)) * way, 0.0, now.place)
		going = false
		if _tick % 2 == 0:
			_throw(0, way, 60.0, now)
		return
	for i in 4:
		_ways[i] = turned.x if i % 2 == 0 else turned.y
	if absf(speed) > WALKS:
		go(now.place, _ways, speed, delta)
		if now.state == &"CHARGE" and _tick % 3 == 0:
			_throw(1, -way, 80.0, now)
	else:
		stay(now.place, _ways, moment.spread, delta)
		if moment.state == &"WINDUP":
			_paw(now)


## they slide away from under it
func give_way(now: CreatureInput, delta: float) -> void:
	for i in 4:
		drag(i, move_toward(feet[i].position.x, now.place.x + DEAD[i] * now.facing, 70.0 * delta), 0.0, now.place)


## two scrapes of the near hoof
func _paw(now: CreatureInput) -> void:
	for k in 2:
		var u := (now.progress - 0.26 - 0.21 * k) / 0.19
		if u < 0.0 or u >= 1.0:
			continue
		var back := smoothstep(0.0, 0.55, u)
		var again := smoothstep(0.55, 1.0, u)
		drag(2, now.place.x + (lerpf(12.0, 3.0, back) + (9.0 - 4.5 * k) * again) * now.facing, 4.5 * sin(PI * again), now.place)
		if u < 0.55 and _tick % 2 == 0:
			_throw(2, -now.facing, 90.0, now)


func _throw(foot: int, way: float, hard: float, now: CreatureInput) -> void:
	_crumbs.drop(feet[foot].position, Vector2(way * _dice.randf_range(0.3, 1.0) * hard, -_dice.randf_range(0.3, 1.0) * hard), 0.4, now.place.y)
