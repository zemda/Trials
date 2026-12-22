class_name AssassinFall
extends RefCounted
## the blast throws it on its back, and its hands still go after the heart

enum { HEAD, CHEST, HIPS, FOOT, FAR_FOOT, COUNT }

const Weight := AssassinBody.Weight
const GRAVITY := Vector2(0.0, 900.0)
const THROW := Vector2(120.0, -145.0)
## how much of the throw each one gets, the head goes first and the feet stay
const SPIN: PackedVector2Array = [Vector2(1.55, 0.8), Vector2(1.3, 0.9), Vector2(1.0, 1.0), Vector2(0.3, 1.1), Vector2(0.45, 0.9)]
## how high over the floor each comes to rest
const HIGH: PackedFloat32Array = [4.0, 2.5, 2.2, 1.6, 1.6]
const SLIDES := 0.4
const HALF_HEAD := 6.0
const KEEP := 0.35
## its head comes down on the crown, tipped so far, and falls on its cheek in so many seconds, with one bounce
const TIPS := 0.75
const ROLLS := 0.3
const NECK := 5.0
const RESTS := 6.0
const STRETCHES := 0.2
const KICKS := 900.0
## near and far hand from its chest: after the heart, limp, and once more after it
const AFTER: PackedVector2Array = [Vector2(8.6, -2.0), Vector2(9.2, 0.6)]
const LIMP: PackedVector2Array = [Vector2(8.6, 0.8), Vector2(4.6, 1.4)]
const AGAIN: PackedVector2Array = [Vector2(7.6, -6.4), Vector2(4.6, 1.4)]
## seconds from its landing in which they try again
const TRIES := Vector2(0.35, 1.0)
const DEEPEST := 1500.0
const RAGS := Vector2(-1.45, -1.2)

var lies := false
## seconds since it came down
var down := 0.0

var _bones := VerletBody.new()
var _way := 1.0
var _from := 0.0
## seconds since its head came down
var _rolls := 0.0


func _init(body: AssassinBody, weights: Weights, way: float, delta: float) -> void:
	_way = way
	_from = body.chest.y
	body.limp = true
	body.turn = Vector2(way, way)
	_bones.keep = pow(KEEP, delta)
	for at: Vector2 in [body.head, body.chest, body.hips, body.feet[0], body.feet[1]]:
		_bones.add_point(at)
	for i in COUNT:
		_bones.push(i, THROW * SPIN[i] * Vector2(-way, 1.0), delta)
	_bones.link(HEAD, CHEST)
	_bones.link(CHEST, HIPS)
	_bones.link(HEAD, HIPS)
	for side in 2:
		_bones.tie(HIPS, FOOT + side, AssassinBody.LEG * 2.0 - 0.3)
	# the heart is gone, its hands get those two springs
	weights.at[Weight.HANDS] = body.hand - body.chest
	weights.at[Weight.HEART] = body.far_hand - body.chest
	weights.rate[Weight.HANDS] = Vector2.ZERO
	weights.rate[Weight.HEART] = Vector2.ZERO


func aim(goals: PackedVector2Array) -> void:
	var hands := AFTER if down == 0.0 else AGAIN if down > TRIES.x and down < TRIES.y else LIMP
	goals[Weight.HANDS] = hands[0] * Vector2(_way, 1.0)
	goals[Weight.HEART] = hands[1] * Vector2(_way, 1.0)
	goals[Weight.RAGS] = RAGS * _way


func step(probe: TerrainProbe, delta: float) -> void:
	if down > 0.0 and down < STRETCHES:
		for side in 2:
			_bones.push(FOOT + side, Vector2(KICKS * _way * delta, 0.0), delta)
	_bones.step(GRAVITY, delta)
	for i in COUNT:
		_touch(i, probe, delta)
	_keep_head_out(probe)
	if down > 0.0:
		down += delta
	if _rolls > 0.0:
		_rolls += delta
	var chest := _bones.points[CHEST]
	lies = down > 0.0 and chest.distance_to(_bones.previous[CHEST]) < RESTS * delta or chest.y > _from + DEEPEST


func _touch(i: int, probe: TerrainProbe, delta: float) -> void:
	var at := _bones.points[i]
	var was := _bones.previous[i]
	var hit := probe.cast(was, at + Vector2(0.0, HIGH[i]))
	if hit == null:
		return
	if hit.normal.y < -0.5:
		at.y = hit.point.y - HIGH[i]
		was = Vector2(lerpf(at.x, was.x, SLIDES), at.y)
		if i == CHEST and down == 0.0:
			down = delta
		elif i == HEAD and _rolls == 0.0:
			_rolls = delta
	else:
		at = hit.point + hit.normal * 0.5
		was = at
	_bones.points[i] = at
	_bones.previous[i] = was


func _keep_head_out(probe: TerrainProbe) -> void:
	var head := _bones.points[HEAD]
	var side := signf(head.x - _bones.previous[HEAD].x) * HALF_HEAD
	var wall := probe.wall_at(head, side) if side != 0.0 else INF
	if is_finite(wall):
		_bones.points[HEAD].x = wall - side


func pose(body: AssassinBody, at: PackedVector2Array) -> void:
	var points := _bones.points
	body.head = points[HEAD]
	body.chest = points[CHEST]
	body.hips = points[HIPS]
	body.hand = body.chest + at[Weight.HANDS]
	body.far_hand = body.chest + at[Weight.HEART]
	body.feet[0] = points[FOOT] - AssassinBody.ANKLE
	body.feet[1] = points[FAR_FOOT] - AssassinBody.ANKLE
	body.knees = Vector2(0.3 * _way, -1.0)
	body.rags = at[Weight.RAGS]
	if _rolls == 0.0:
		body.nod = (body.head - body.hips).angle() + AssassinBody.QUARTER
		return
	if body.crown == 0.0:
		body.crown = 1.0 if body.head.x > body.chest.x else -1.0
	var left := maxf(1.0 - _rolls / ROLLS, 0.0)
	var tip := TIPS * left * absf(cos((1.0 - left) * AssassinBody.QUARTER * 3.0))
	body.nod = tip * body.crown
	body.head.y -= NECK * sin(tip)
