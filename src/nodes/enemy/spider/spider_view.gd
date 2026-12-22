class_name SpiderView
extends CreatureView

## places, then pairs: look and bite, turn of the head, and how far a front foot feels ahead
enum Weight { BODY, HEAD, FORE, HIND, FACE, TURN, FEEL }
enum Whim { STRUGGLE, TAP, FEEL }

## seconds between two of the same whim
const PAUSES: PackedVector2Array = [Vector2(2.0, 6.0), Vector2(1.4, 4.6), Vector2(0.5, 1.3)]
const SIGHT := 150.0
## he begs when somebody is this near
const BEGS := 105.0
## how far the two ends of the catch sag, and how far they come off their seats (px)
const SAG := Vector2(0.5, 1.4)
const SLACK := 6.0
## he is what hurts, so his middle stays this close to where it hurts
const CLOSE := 2.5
const LONG := 12.0
## where the line leaves it, behind his head
const SPINNERET := Vector2(-12.5, -2.0)
const STANDS := 7.0
const HOLDS_STILL := 0.5
const TAP := 0.16
## of a cycle of steps (px)
const STRIDE := 24.0
const FEELS := 0.8

var _in: SpiderInput
var _parts: SpiderParts
var _catch := SpiderCatch.new()
var _whims: Whims
var _facing := 1.0
var _phase := 0.0
var _along := Vector2.RIGHT
var _down := Vector2.DOWN
var _seats := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _bumps := 0
var _laid := false
## seconds since it took fright, tapped, felt ahead
var _still := INF
var _taps := INF
var _tapping := 0
var _feels := INF


func _init() -> void:
	_in = SpiderInput.new()
	now = _in


func _sense() -> void:
	var spider := _host as Spider
	var body := spider.body
	var legs := spider.legs
	_in.place = body.hub
	_in.tilt = body.angle
	_in.facing = spider.direction
	_in.state = spider.state_name()
	_in.progress = spider.fsm.current_state.progress()
	_in.kind = SpiderInput.Kind.LETHAL if spider.lethal else 0
	_in.bumps = spider.touches
	_in.silk = spider.silk
	_in.free = 0
	for i in SpiderLegs.COUNT:
		_in.feet[i] = legs.foot[i]
		_in.bends[i] = legs.bend(i)
		if legs.mode[i] == SpiderLegs.Mode.FREE:
			_in.free |= 1 << i
	_in.noticed = false
	if spider.player != null:
		_in.look = spider.player.global_position + Spider.PLAYER_CHEST - _in.place
		_in.noticed = _in.look.length_squared() < SIGHT * SIGHT


func _begin() -> void:
	_facing = now.facing
	_bumps = _in.bumps
	_laid = false
	_still = INF
	_taps = INF
	_feels = INF
	if _parts == null:
		_parts = SpiderParts.new(figure, now.kind & SpiderInput.Kind.LETHAL != 0)
		_whims = Whims.new(dice, PAUSES)
	weights.at[Weight.TURN].x = _facing
	_turn_goals()
	weights.settle()
	_catch.settle(_seat())


func _mood() -> StringName:
	match now.state:
		&"STAND", &"PAUSE":
			if now.noticed:
				return &"WATCH"
			return &"LISTEN" if _still < HOLDS_STILL else &"STAND"
		&"REAR":
			return &"TENSE"
		&"LOST":
			return &"HANG"
	return now.state


func _step_phase() -> float:
	return _phase


func _state_changed(was: StringName) -> void:
	match now.state:
		&"DROP":
			_catch.spin += dice.randf_range(5.0, 7.0) * signf(dice.randf() - 0.5)
		&"HANG":
			_catch.struggle(0)
		&"TENSE", &"REAR":
			_catch.struggle(0)
			_taps = INF
			_feels = INF
		&"STAND", &"WALK", &"PAUSE":
			if was == &"DROP":
				weights.rate[Weight.BODY] += _down * 60.0


func _aim(delta: float) -> void:
	_facing = move_toward(_facing, now.facing, delta * 2.0 / SpiderBody.TURN_TIME)
	if now.noticed and moment.heed > 0.0:
		_heed()
	if not moment.still:
		_fidget(delta)
	_turn_goals()


func _follow(delta: float) -> void:
	# the last of a warning stands dead still, only the line falls on
	if moment.still and _laid:
		_parts.lay_silk(_in.silk, _tail())
		return
	_laid = true
	_phase = fposmod(_phase + speed.length() * delta / STRIDE, 1.0)
	if _in.bumps != _bumps:
		_bumps = _in.bumps
		_bump()
	for i in 2:
		_hold(Weight.FORE + i, _seats[i])
	_catch.spin += dice.randf_range(-1.0, 1.0) * speed.length() * SpiderCatch.SHAKES
	var seat := _seat()
	if _catch.step(seat, _pull(), Spider.BODY_HEIGHT - 0.4 if _in.free != 255 else INF, dice, delta):
		_shoved(seat)
	_lay(seat)


## from how it would look on a floor to how it is turned now
func _turn_goals() -> void:
	_along = Vector2.from_angle(_in.tilt)
	_down = Vector2(-_along.y, _along.x)
	var goals := weights.goals
	goals[Weight.BODY] = _turned(goals[Weight.BODY], _facing)
	goals[Weight.HEAD] = _turned(goals[Weight.HEAD], weights.at[Weight.TURN].x)
	for i in 2:
		_seats[i] = _turned(goals[Weight.FORE + i], _facing)
		goals[Weight.FORE + i] = _seats[i] + Vector2(0.0, SAG[i])
	goals[Weight.TURN] = Vector2(now.facing, 0.0)
	goals[Weight.FEEL] = _reach_ahead()


func _turned(place: Vector2, way: float) -> Vector2:
	return _along * place.x * way + _down * place.y


func _heed() -> void:
	var way := _side(weights.at[Weight.TURN].x)
	var to := now.look - weights.at[Weight.HEAD]
	var up := atan2(to.dot(_down), maxf(to.dot(_along) * way, 10.0))
	weights.goals[Weight.FACE].x += clampf(up, -0.9, 0.9) * moment.heed


func _fidget(delta: float) -> void:
	_still += delta
	_taps += delta
	_feels += delta
	if _whims.due(Whim.STRUGGLE, delta):
		_catch.struggle(dice.randi_range(1, 3))
		if now.noticed:
			_whims.again(Whim.STRUGGLE, dice.randf_range(0.7, 2.2))
	if now.state != &"STAND" or _still < HOLDS_STILL:
		return
	if now.noticed:
		if _whims.due(Whim.FEEL, delta):
			_feels = 0.0
	elif _whims.due(Whim.TAP, delta):
		_taps = 0.0
		_tapping = dice.randi_range(0, SpiderLegs.COUNT - 1)


## a front foot lets go and feels towards him
func _reach_ahead() -> Vector2:
	if _feels > FEELS or not now.noticed:
		return Vector2.ZERO
	var to := (now.look - _turned(Vector2(22.0, Spider.BODY_HEIGHT), _facing)).limit_length(9.0)
	return _down * minf(to.dot(_down), -2.5) + _along * to.dot(_along)


func _pull() -> Vector2:
	var pull := Vector2(0.0, SpiderCatch.WEIGHT)
	if now.noticed and moment.heed > 0.0 and now.look.length_squared() < BEGS * BEGS:
		var to := (now.place + now.look - _catch.shoulder).normalized()
		pull += to * SpiderCatch.REACHES + Vector2(dice.randf_range(-400.0, 400.0), dice.randf_range(-400.0, 400.0))
	return pull


func _hold(end: int, seat: Vector2) -> void:
	var off := weights.at[end] - seat
	if off.length_squared() < SLACK * SLACK:
		return
	var out := off.normalized()
	var hard := weights.rate[end].dot(out)
	weights.at[end] = seat + out * SLACK
	if hard > 0.0:
		weights.rate[end] -= out * hard * 1.25
		weights.rate[Weight.BODY] += out * hard * 0.2


## him, between his two ends. seen from the front he is shorter
func _seat() -> Transform2D:
	var fore := weights.at[Weight.FORE] - _seats[0]
	var hind := weights.at[Weight.HIND] - _seats[1]
	var way := _side(_facing)
	var lean := (fore - hind).dot(_down) / LONG * way
	var at := now.place + (_seats[0] + _seats[1]) * 0.5 + ((fore + hind) * 0.5).limit_length(CLOSE)
	return Transform2D(_in.tilt + lean, Vector2(way * lerpf(0.8, 1.0, absf(_facing)), 1.0), 0.0, at)


func _shoved(seat: Transform2D) -> void:
	var way := seat.basis_xform(_catch.bulge_at.normalized())
	weights.rate[Weight.HIND] += way * 55.0
	weights.rate[Weight.FORE] += way * 25.0
	weights.rate[Weight.BODY] += way * 45.0
	weights.rate[Weight.HEAD] += way * 30.0
	_catch.jerk(Vector2(dice.randf_range(-1.2, 1.2), dice.randf_range(-1.6, 0.4)))
	_still = 0.0


func _bump() -> void:
	var way := -signf(now.look.x) if now.look.x != 0.0 else -_facing
	weights.rate[Weight.HIND] += Vector2(way * 110.0, -30.0)
	weights.rate[Weight.FORE] += Vector2(way * 60.0, 0.0)
	weights.rate[Weight.BODY] += Vector2(way * 50.0, 0.0)
	_catch.spin += 3.5 * way
	_catch.struggle(2)


func _lay(seat: Transform2D) -> void:
	var at := weights.at
	var body := now.place + at[Weight.BODY]
	var front := 0 if _facing > 0.0 else 3
	if _taps < TAP:
		_parts.lay_legs(_in, body, _along, -_down, seat, _tapping, _down * -2.5 * sin(PI * _taps / TAP))
	else:
		_parts.lay_legs(_in, body, _along, -_down, seat, front, at[Weight.FEEL] if _in.free & 1 << front == 0 else Vector2.ZERO)
	var tail := _tail()
	_parts.lay_body(body, _in.tilt, tail)
	var turn := at[Weight.TURN].x
	var way := _side(turn)
	var head := Transform2D(_in.tilt + at[Weight.FACE].x * way, Vector2(way * maxf(absf(turn), 0.65), 1.0), 0.0, now.place + at[Weight.HEAD])
	_parts.lay_head(head, at[Weight.FACE].y, _eyes(head))
	_parts.lay_catch(seat, _catch)
	_parts.lay_silk(_in.silk, tail)


func _tail() -> Vector2:
	return now.place + _turned(SPINNERET, _facing) + weights.at[Weight.HIND] - _seats[1]


func _eyes(head: Transform2D) -> Vector2:
	if not now.noticed:
		return Vector2.ZERO
	return head.basis_xform_inv(now.look).limit_length(0.8)


static func _side(turn: float) -> float:
	return 1.0 if turn >= 0.0 else -1.0
