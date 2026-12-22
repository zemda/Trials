class_name QuillerView
extends CreatureView

enum Kind { SHIELDED = 1, LOCKED = 2, WARY = 4 }
enum Whim { SHIFT, SHIVER }

const Weight := QuillerBody.Weight
const Part := QuillerBody.Part
## from this bit of kind on it counts what its board has stopped
const STOPS := 3
const STOPS_COUNTED := 8
## seconds between two of the same whim
const PAUSES: PackedVector2Array = [Vector2(5.0, 11.0), Vector2(1.2, 4.0)]
const STANCE: PackedFloat32Array = [5.0, -5.0]
const STEPS: PackedFloat32Array = [0.0, 0.5]
## its feet stand the same whichever way it looks
const WAYS: PackedFloat32Array = [1.0, 1.0]
const FAR := 400.0
## it sees a bolt come back from here on (px)
const WARY := 120.0
## share of the aim until the bow is drawn
const DRAWN := 0.64
## seconds in which a bolt it does not shoot goes back
const PUTS_BACK := 0.5
## hips, chest and head for a shot straight up and straight down
const UP: PackedVector2Array = [Vector2(0.4, 1.4), Vector2(-1.4, 2.4), Vector2(-5.2, 4.0)]
const DOWN: PackedVector2Array = [Vector2(-1.4, -0.4), Vector2(1.6, -0.8), Vector2(3.2, -0.8)]
const FACE_LATE := 0.12
const DOZES := Vector2(4.0, 8.0)
## how far the board is lifted against a bolt (px)
const LIFTED := 9.0

var _body: QuillerBody
var _bolts: QuillerBolts
var _bow: QuillerBow
var _legs: LegSet
var _whims: Whims
var _fall: QuillerFall
var _kind := -1
var _stops := 0
## seconds since it noticed him
var _knows := 0.0
var _doze := 0.0
var _doze_long := 6.0


func _ready() -> void:
	super()
	if _host is Quiller:
		(_host as Quiller).died.connect(_on_died)


func _sense() -> void:
	if _stays:
		return
	var quiller := _host as Quiller
	now.place = quiller.global_position
	now.facing = quiller.facing
	now.state = quiller.state_name()
	now.progress = quiller.fsm.current_state.progress()
	now.on_floor = quiller.is_on_floor()
	now.kind = (Kind.SHIELDED if quiller.shielded else 0) | (Kind.LOCKED if quiller.is_locked() else 0) \
			| (Kind.WARY if _comes_back() else 0) | (quiller.stopped % STOPS_COUNTED) << STOPS
	if now.state == &"AIM":
		now.noticed = true
		now.look = Quiller.MUZZLE + quiller.aim_direction * FAR
		return
	var player := quiller.get_player()
	now.noticed = player != null and quiller.vision.sees_player
	if now.noticed:
		now.look = player.global_position + QuillerAim.CHEST - now.place


func _comes_back() -> bool:
	if get_tree().get_first_node_in_group(LevelManager.DEBRIS) == null:
		return false
	for node in get_tree().get_nodes_in_group(LevelManager.DEBRIS):
		var shot := node as Projectile
		if shot != null and shot.reflected and shot.global_position.distance_squared_to(now.place + Quiller.MUZZLE) < WARY * WARY:
			return true
	return false


func _begin() -> void:
	var way := now.facing
	for i in QuillerBody.PLACES:
		weights.goals[i].x *= way
	weights.goals[Weight.TURN] = Vector2(way, way)
	weights.settle()
	if _body == null:
		_body = QuillerBody.new(figure)
		_bolts = QuillerBolts.new(figure)
		_bow = QuillerBow.new(figure)
		_legs = LegSet.new(probe, dice, STANCE, STEPS, STEPS)
		_whims = Whims.new(dice, PAUSES)
		_doze_long = dice.randf_range(DOZES.x, DOZES.y)
		_doze = dice.randf()
	_legs.plant(now.place, 1.0)
	_body.feel(probe, now.place)
	_bolts.feel(probe, now.place)
	_fall = null
	_bow.leaves = 0
	_bow.raised = 1.0 if now.kind & Kind.LOCKED else 0.0
	if _host is Quiller:
		_bow.flies = (_host as Quiller).bolt_speed / Engine.physics_ticks_per_second
	_bolts.in_hand = false
	_bolts.floor_ends = QuillerBolts.ENDLESS
	_bow.work = minf(now.progress / DRAWN, 1.0) if now.state == &"AIM" else 0.0
	_bow.show_bolt(false)
	_bow.grip = now.place + weights.at[Weight.BOW]
	_stops = now.kind >> STOPS
	_bow.line = _line_of_shot() if now.state == &"AIM" else Vector2(way, 0.0)
	if now.state == DEAD:
		_fall = _throw_down(true)
	_dress()


func _mood() -> StringName:
	if now.kind & Kind.WARY and now.state != &"AIM" and now.state != DEAD:
		return &"WARY"
	match now.state:
		&"AIM":
			return &"LOCKED" if now.kind & Kind.LOCKED else now.state
		&"WATCH":
			return now.state if now.noticed and _knows > FACE_LATE else &"IDLE"
	return now.state


func _state_changed(was: StringName) -> void:
	match now.state:
		&"FIRE":
			if was == &"AIM":
				_let_go()
		DEAD:
			if _bow.leaves > 0:
				_bow.show_bolt(false)
			weights.at[Weight.HAND] = _bow.hand - now.place
			_fall = _throw_down(false)
	_dress()


func _throw_down(lies: bool) -> QuillerFall:
	return QuillerFall.new(now, _body, _bow, _bolts, probe, skin.crumbs, dice, lies)


func _dress() -> void:
	_kind = now.kind
	figure.show_part(Part.BOARD, _kind & Kind.SHIELDED != 0)
	figure.show_part(Part.POINT, now.state != DEAD and (_kind & Kind.LOCKED != 0 or _bow.leaves > 0))
	figure.show_part(Part.FATAL, now.state == DEAD)
	figure.fade(_fall != null and _fall.lies)


func _line_of_shot() -> Vector2:
	return (now.look - Quiller.MUZZLE).normalized()


func _aim(delta: float) -> void:
	var goals := weights.goals
	var turn := weights.at[Weight.TURN]
	if now.state == DEAD:
		_fall.aim(weights, _body, delta)
		return
	if now.noticed and _knows == 0.0:
		_shiver(6.0)
	_knows = _knows + delta if now.noticed else 0.0
	var heads := signf(now.look.x) if now.noticed and _knows > FACE_LATE and absf(now.look.x) > 6.0 else now.facing
	goals[Weight.TURN] = Vector2(heads, now.facing)
	if now.kind & (Kind.WARY | Kind.LOCKED) == Kind.WARY:
		goals[Weight.BOARD].y = LIFTED
	if now.state == &"AIM":
		_bow.line = _line_of_shot()
		for i in 3:
			goals[i] += UP[i] * maxf(-_bow.line.y, 0.0) + DOWN[i] * maxf(_bow.line.y, 0.0)
	if now.noticed and moment.heed > 0.0:
		_heed(goals)
	if moment.state == &"IDLE":
		_sleep(goals, delta)
	for i in QuillerBody.PLACES:
		goals[i].x *= turn.y


func _heed(goals: PackedVector2Array) -> void:
	var to := now.look - weights.at[Weight.HEAD]
	var up := clampf(atan2(to.y, maxf(absf(to.x), 10.0)), -1.15, 0.9) * moment.heed
	goals[Weight.FACE].x += up
	goals[Weight.STRING].x += up * 0.7


## it leans on its bow and nods off, until its head slips and it starts
func _sleep(goals: PackedVector2Array, delta: float) -> void:
	_doze += delta / _doze_long
	if _doze >= 1.0:
		_doze = -0.12
		_doze_long = dice.randf_range(DOZES.x, DOZES.y)
		weights.rate[Weight.HEAD] += Vector2(-30.0 * now.facing, -150.0)
		weights.rate[Weight.FACE].x -= 12.0
		weights.rate[Weight.CHEST].y -= 60.0
		_shiver(5.0)
	var deep := maxf(_doze, 0.0) ** 2.0
	goals[Weight.CHEST] += Vector2(0.8, 1.4) * deep
	goals[Weight.HEAD] += Vector2(1.2, 3.4) * deep
	goals[Weight.FACE].x += 0.5 * deep
	if _whims.due(Whim.SHIFT, delta):
		_legs.shift(dice.randi_range(0, 1), dice.randf_range(-1.6, 1.6), now.place)
	if _whims.due(Whim.SHIVER, delta):
		_shiver(dice.randf_range(0.8, 2.0))


## all bolts in its back, each by itself
func _shiver(hard: float) -> void:
	for i: int in [Weight.BOLTS, Weight.MORE_BOLTS]:
		weights.rate[i] += Vector2(dice.randf_range(-hard, hard), dice.randf_range(-hard, hard))


## the string goes and all of the hunch shakes
func _let_go() -> void:
	_bow.leaves = 1
	_bow.work = 0.0
	weights.at[Weight.HAND] = _bow.hand - now.place
	weights.rate[Weight.HAND] = -_bow.line * 150.0
	weights.rate[Weight.CHEST] += -_bow.line * 46.0
	weights.rate[Weight.HEAD] += Vector2(-_bow.line.x * 60.0, 30.0)
	weights.rate[Weight.RAGS].x -= now.facing * 6.0
	_shiver(9.0)


func _follow(delta: float) -> void:
	if now.kind != _kind:
		_dress()
	if now.kind >> STOPS != _stops:
		_stops = now.kind >> STOPS
		_stop_bolt()
	var at := weights.at
	if now.state == DEAD:
		if _fall.step(weights, _legs, now, since, delta):
			_dress()
	else:
		_legs.ride()
		_legs.stay(now.place, WAYS, 0.0, delta)
	_body.take(now.place, at)
	_work(delta)
	_bolts.lay(_body, at, now.place.y)
	if now.state == DEAD:
		_body.lay(at, _legs.feet, now.place + at[Weight.HAND], now.place + at[Weight.BOW], now.place.y)
		_fall.lay(_body, _bow, figure)
		return
	var was := _bow.leaves
	_bow.hold(now.place, weights, _body, _bolts, now.state == &"AIM", delta)
	if was > 0 and _bow.leaves == 0:
		_dress()
	_body.lay(at, _legs.feet, _bow.hand, _bow.grip, now.place.y)
	_bow.lay()


## the bolt on its way from its back to the string, and the next one that comes out
func _work(delta: float) -> void:
	if now.state == &"AIM":
		var was := _bow.work
		_bow.work = maxf(was, minf(now.progress / DRAWN, 1.0))
		if was < QuillerBow.GIVES and _bow.work >= QuillerBow.GIVES:
			_tear_out()
	elif now.state != DEAD:
		_bow.work = maxf(_bow.work - delta / PUTS_BACK, 0.0)
	if now.state == &"FIRE":
		var share := clampf((now.progress - 0.2) / 0.72, 0.0, 1.0) * 3.0
		_bolts.grown = (floorf(share) + smoothstep(0.0, 0.5, fposmod(share, 1.0))) / 3.0
	elif now.state != DEAD:
		_bolts.grown = 1.0
	_bolts.pulled = _bow.pull(0.3 * sin(since * 90.0))
	if now.state != DEAD:
		_bolts.in_hand = _bow.work >= QuillerBow.OUT or _bow.leaves > 0


func _tear_out() -> void:
	weights.rate[Weight.CHEST] += Vector2(now.facing * 50.0, 50.0)
	weights.rate[Weight.HEAD].y -= 60.0
	_shiver(6.0)
	for i in 4:
		skin.crumbs.drop(_bolts.point, Vector2(-now.facing * dice.randf_range(4.0, 40.0), dice.randf_range(-70.0, -20.0)), 0.5, now.place.y)


func _stop_bolt() -> void:
	weights.rate[Weight.BOW].x -= now.facing * 90.0
	weights.rate[Weight.BOARD] += Vector2(-9.0, 90.0)
	weights.rate[Weight.CHEST].x -= now.facing * 60.0
	weights.rate[Weight.HEAD].x -= now.facing * 40.0
	_shiver(7.0)
	for i in 7:
		skin.crumbs.drop(_bow.grip + Vector2(now.facing * 2.0, dice.randf_range(0.0, 9.0)),
				Vector2(now.facing * dice.randf_range(10.0, 60.0), dice.randf_range(-80.0, 10.0)), 0.6, now.place.y)


## its host is freed in this tick
func _on_died() -> void:
	if skin == null:
		return
	_sense()
	now.state = DEAD
	now.progress = 0.0
	_stay_here()
