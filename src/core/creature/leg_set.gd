class_name LegSet
extends RefCounted
## any number of planted feet. going is one cycle of distance in which every foot has its own place

const DROP := 14.0
## a goal that moved less than this stays (px)
const SAME := 2.0
const UNEVEN := 0.25
const TOE := 3.0
## how much further than its reach a planted foot may be left behind (px)
const STRETCH := 5.0
## seconds of a step out of turn
const CATCH_UP := 0.08
## a step this far ahead of its turn ends before the next begins
const EARLY := 0.25

var feet: Array[GaitFoot] = []
## where in the cycle it is, a body that nods with its steps reads it
var phase := 0.0
var going := false
## x of a wall no step goes past
var wall := INF
## how far the ground took its feet along in this tick (px)
var carried := 0.0

## each pair is slow and fast: length of a cycle, reach before and behind, height of a step, the speeds
var stride := Vector2(36.0, 78.0)
var reach := Vector2(10.5, 9.0)
var lift := Vector2(3.0, 6.5)
var speeds := Vector2(60.0, 380.0)
## seconds of a step on the spot and how far off a foot may stand before it takes one
var step_time := 0.16
var loose := 3.0

var _rest: PackedFloat32Array
var _slow: PackedFloat32Array
var _fast: PackedFloat32Array
var _ground: FootholdSearch
var _dice: RandomNumberGenerator


## where the feet stand under a body that looks right, and when in the cycle each comes down
func _init(probe: TerrainProbe, dice: RandomNumberGenerator, rest: PackedFloat32Array, slow: PackedFloat32Array, fast: PackedFloat32Array) -> void:
	_ground = FootholdSearch.new(probe, DROP)
	_dice = dice
	_rest = rest
	_slow = slow
	_fast = fast
	for x in rest:
		feet.append(GaitFoot.new())


func plant(stand: Vector2, way: float) -> void:
	going = false
	for i in feet.size():
		_stand_at(i, stand.x + _rest[i] * way, stand)


## first of all, what stands goes where the ground goes
func ride() -> void:
	carried = 0.0
	for foot in feet:
		if foot.stands:
			var was := foot.position.x
			foot.position = foot.hold.follow()
			carried = foot.position.x - was


## ways has one for each foot, a body turns bit by bit
func go(stand: Vector2, ways: PackedFloat32Array, speed: float, delta: float) -> void:
	var heading := signf(speed)
	var pace := clampf(inverse_lerp(speeds.x, speeds.y, absf(speed)), 0.0, 1.0)
	var long := lerpf(stride.x, stride.y, pace)
	var ahead := lerpf(reach.x, reach.y, pace)
	var held := 2.0 * ahead / long
	var begins := not going
	if begins:
		going = true
		phase = 0.0
	var turned := absf(speed) * delta / long
	phase = fposmod(phase + turned, 1.0)
	# one a little ahead waits for its turn, but not still in the air
	var least := 0.5 * turned / (1.0 - held)
	for i in feet.size():
		var foot := feet[i]
		var at := fposmod(phase - lerpf(_slow[i], _fast[i], pace), 1.0)
		var home := stand.x + _rest[i] * ways[i]
		if at < held:
			if foot.swings:
				foot.swing(delta / CATCH_UP)
			elif not foot.stands or absf(foot.position.x - home) > ahead + STRETCH:
				_step_to(i, home + heading * ahead * (1.0 - 2.0 * at / held), lift.x, 0.0, stand)
			continue
		var due := (at - held) / (1.0 - held)
		if foot.swings and foot.progress > due + EARLY:
			foot.swing(delta / CATCH_UP)
			continue
		var to := _before_wall(home + heading * ((1.0 - at) * long + ahead), stand.x)
		if not foot.swings:
			_step_to(i, to, lerpf(lift.x, lift.y, pace), 0.4, stand)
		elif absf(to - foot.aim) > SAME:
			var goal := _ground.near(to, stand)
			if goal != null:
				foot.redirect(goal)
				foot.aim = to
		if foot.swings:
			foot.swing(clampf(due - foot.progress, least, maxf(least, delta / 0.1)))
		else:
			foot.hang(Vector2(home, stand.y + GaitFoot.HANG), Vector2(speed * delta, 0.0), delta)


## the foot furthest from its place steps first, never more than two at a time
func stay(stand: Vector2, ways: PackedFloat32Array, spread: float, delta: float) -> void:
	going = false
	var worst := -1
	var most := loose
	var busy := 0
	for i in feet.size():
		var foot := feet[i]
		if foot.swings:
			busy += 1
			foot.swing(delta / step_time)
			continue
		var off := absf(foot.position.x - _place(i, stand.x, ways[i], spread)) if foot.stands else INF
		if off > most:
			most = off
			worst = i
	if worst >= 0 and busy < 2:
		_step_to(worst, _place(worst, stand.x, ways[worst], spread) + _dice.randf_range(-0.8, 0.8), lift.x, 0.0, stand)


func shift(i: int, by: float, stand: Vector2) -> void:
	if feet[i].stands:
		_step_to(i, feet[i].position.x + by, lift.x * 0.7, 0.0, stand)


## a foot that slides over the ground, or is held above it
func drag(i: int, x: float, height: float, stand: Vector2) -> void:
	_stand_at(i, x, stand)
	feet[i].position.y -= height


func _place(i: int, x: float, way: float, spread: float) -> float:
	return x + (_rest[i] + signf(_rest[i]) * spread) * way


func _step_to(i: int, x: float, height: float, peel: float, stand: Vector2) -> void:
	var goal := _ground.near(_before_wall(x, stand.x), stand)
	if goal == null:
		feet[i].hang(Vector2(x, stand.y + GaitFoot.HANG), Vector2.ZERO, 1.0)
		return
	feet[i].swing_to(goal, height * (1.0 + _dice.randf_range(-UNEVEN, UNEVEN)), peel, peel)
	feet[i].aim = x


func _stand_at(i: int, x: float, stand: Vector2) -> void:
	var hold := _ground.near(_before_wall(x, stand.x), stand)
	if hold == null:
		feet[i].hang(Vector2(x, stand.y + GaitFoot.HANG), Vector2.ZERO, 1.0)
	else:
		feet[i].stand_on(hold)


func _before_wall(x: float, from: float) -> float:
	if is_inf(wall):
		return x
	return minf(x, wall - TOE) if wall > from else maxf(x, wall + TOE)
