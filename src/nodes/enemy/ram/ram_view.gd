class_name RamView
extends CreatureView

enum Kind { BLINKERS = 1, KILLS = 2, HASTY = 4 }
enum Whim { SHIFT, TWITCH, FLICK, SHAKE }

const Weight := RamBody.Weight
## seconds between two of the same whim
const PAUSES: PackedVector2Array = [Vector2(3.6, 6.4), Vector2(2.6, 5.4), Vector2(1.6, 5.0), Vector2(9.0, 18.0)]
const SKULL_LONG := 16.4
## its breath goes out when the flank falls faster than this
const BLOWS := -0.9
const SHORT_WARNING := 0.35
const SENSES := 1.5
const LOADED := 1.4
const LEANS := 3.0
const TRIES := &"STUN"
const SOLID := float(RamDead.SOLID_TICKS) / RamDead.VANISH_TICKS

var _body: RamBody
var _legs: RamLegs
var _whims: Whims
var _wool: RamWool
var _fall: RamFall
var _lean := Vector2.ZERO
var _leans_to := Vector2.ZERO
var _pressed := false
var _loaded := false
var _blowing := false
var _kind := -1
var _room := INF
var _room_behind := INF
var _tick := 0
## seconds since a shake began
var _shakes := INF
var _shake_long := 0.0


func _sense() -> void:
	var ram := _host as Ram
	var player := ram.target()
	now.place = ram.global_position
	now.facing = ram.facing
	now.state = ram.state_name()
	now.progress = ram.fsm.current_state.progress()
	now.on_floor = ram.is_on_floor()
	now.kind = (0 if ram.sees_behind else Kind.BLINKERS) | (Kind.KILLS if ram.lethal else 0) | (Kind.HASTY if ram.windup_time < SHORT_WARNING else 0)
	now.ridden = false
	now.noticed = false
	if player == null:
		return
	var off := player.global_position - now.place
	now.look = off + Vector2(0.0, -16.0)
	now.ridden = absf(off.x) < 40.0 and ram.carries(player)
	now.noticed = now.ridden or (absf(off.x) < 30.0 and off.y < -30.0 and off.y > -56.0) \
			or (off.length() < ram.sight_range * SENSES and (ram.sees_behind or off.x * ram.facing > 0.0))


func _begin() -> void:
	var way := now.facing
	for i in Weight.FACE:
		weights.goals[i].x *= way
	weights.goals[Weight.TURN] = Vector2(way, way)
	weights.goals[Weight.LATE].x = way
	if _legs == null:
		_legs = RamLegs.new(probe, dice, skin.crumbs)
		_whims = Whims.new(dice, PAUSES)
		_body = RamBody.new(figure)
		_wool = RamWool.new(weights, skin.crumbs, dice)
		_fall = RamFall.new(weights, _body, _wool, skin.crumbs, dice)
	_wool.comb(weights.goals, now)
	weights.settle()
	_legs.plant(now.place, way)
	_fall.rest(now.state == DEAD)
	_loaded = now.ridden
	_body.ridden = float(now.ridden)
	_dress()


func _mood() -> StringName:
	match now.state:
		&"IDLE":
			if _legs != null and _legs.going:
				return &"RETURN"
			if now.ridden:
				return &"BEARS"
			return &"WATCH" if now.noticed else now.state
		&"STUN":
			return &"PRESSED" if _pressed else now.state
		&"WINDUP":
			return &"WINDUP_QUICK" if now.kind & Kind.HASTY else now.state
	return now.state


func _step_phase() -> float:
	return _legs.phase if _legs != null else 0.0


func _state_changed(was: StringName) -> void:
	var way := now.facing
	match now.state:
		&"STUN":
			_pressed = was != &"CHARGE" and was != &"SKID"
			if _pressed:
				_crushed()
			else:
				_crash(way)
		&"WAKE":
			_shakes = 0.0
			_shake_long = 0.45
		DEAD:
			_fall.begin()
	_dress()


func _moment_changed() -> void:
	if moment.state == TRIES and moment.from > 0.0 and _legs != null:
		_legs.shift(0, 4.0 * now.facing, now.place)
		_legs.shift(3, -3.0 * now.facing, now.place)


func _dress() -> void:
	_kind = now.kind
	var strikes := now.state == &"WINDUP" or now.state == &"CHARGE"
	_body.dress(_kind & Kind.BLINKERS != 0, _kind & Kind.KILLS != 0 and strikes)
	_body.carries = now.state != DEAD or now.progress < SOLID
	figure.fade(_fall.lies)


func _aim(delta: float) -> void:
	var goals := weights.goals
	var turn := weights.at[Weight.TURN]
	goals[Weight.TURN] = Vector2(now.facing, turn.x)
	goals[Weight.LATE].x = turn.x
	goals[Weight.HAIR].x += speed.x * 0.0021
	if now.noticed and moment.heed > 0.0:
		_heed(goals)
	if now.ridden != _loaded:
		_loaded = now.ridden
		_take(1.0 if _loaded else -0.5)
	if _loaded:
		goals[Weight.WITHERS].y += LOADED
		goals[Weight.RUMP].y += LOADED
	_wool.comb(goals, now)
	if now.state == &"IDLE":
		_fidget(goals, delta)
	if _shakes < _shake_long:
		_shake(goals, delta)
	_blow()
	goals[Weight.WITHERS].x *= turn.y
	goals[Weight.RUMP].x *= weights.at[Weight.LATE].x
	goals[Weight.HEAD].x *= turn.x


func _heed(goals: PackedVector2Array) -> void:
	var to := now.look - weights.at[Weight.HEAD]
	var up := clampf(atan2(to.y, maxf(to.x * now.facing, 12.0)), -1.2, 0.6) * moment.heed
	goals[Weight.FACE].x += up * 0.9
	goals[Weight.HEAD] += Vector2(-4.0, -3.0) * up


func _take(load: float) -> void:
	weights.rate[Weight.WITHERS].y += 100.0 * load
	weights.rate[Weight.RUMP].y += 85.0 * load
	weights.rate[Weight.HEAD].y += 60.0 * load
	weights.rate[Weight.HAIR].y -= 14.0
	_whims.again(Whim.FLICK, 0.22)
	if load > 0.0:
		_wool.press(40.0, now.look.x)
	else:
		_wool.ruffle(40.0, now.look.x)
	_wool.dust(4 if load > 0.0 else 2, 45.0, speed.x, now)


func _fidget(goals: PackedVector2Array, delta: float) -> void:
	if _whims.due(Whim.SHIFT, delta):
		_leans_to = Vector2(dice.randf_range(-1.8, 1.8), dice.randf_range(0.0, 1.8))
		_legs.shift(dice.randi_range(0, 3), dice.randf_range(-2.4, 2.4), now.place)
	if _whims.due(Whim.TWITCH, delta):
		weights.rate[Weight.FACE].x += dice.randf_range(0.9, 1.7) * (1.0 if dice.randf() < 0.5 else -1.0)
	if _whims.due(Whim.FLICK, delta):
		weights.rate[Weight.HAIR].y -= dice.randf_range(9.0, 16.0)
		if dice.randf() < 0.35:
			_whims.again(Whim.FLICK, dice.randf_range(0.2, 0.5))
	if _whims.due(Whim.SHAKE, delta) and not now.noticed:
		_shakes = 0.0
		_shake_long = 0.7
	_lean = _lean.move_toward(_leans_to, LEANS * delta)
	goals[Weight.WITHERS].x += _lean.x
	goals[Weight.RUMP] += _lean


func _blow() -> void:
	var was := _blowing
	_blowing = weights.rate[Weight.LATE].y < BLOWS
	var nose := weights.at[Weight.HEAD] + Vector2(SKULL_LONG * now.facing, 2.0).rotated(weights.at[Weight.FACE].x * now.facing)
	if was or not _blowing or nose.y < -12.0:
		return
	for i in 3:
		skin.crumbs.drop(now.place + nose + Vector2(0.0, i - 1.0), Vector2(dice.randf_range(12.0, 30.0) * now.facing, dice.randf_range(-7.0, 1.0)),
				dice.randf_range(0.4, 0.8), now.place.y, 0.01)


func _shake(goals: PackedVector2Array, delta: float) -> void:
	_shakes += delta
	var u := _shakes / _shake_long
	var strong := 4.0 * u * (1.0 - u) if now.state == &"IDLE" else 1.0 - u
	var beat := _shakes * TAU * 6.5
	goals[Weight.HEAD].x += 5.0 * strong * sin(beat)
	goals[Weight.FACE].x += 0.5 * strong * sin(beat + 0.8)
	goals[Weight.WITHERS].x += 2.2 * strong * sin(beat - 0.9)
	goals[Weight.RUMP].x += 2.2 * strong * sin(beat - 1.9)
	goals[Weight.HAIR] += Vector2(0.35 * sin(beat - 1.4), 0.9 * sin(beat + 1.6)) * strong
	_body.wag = strong * sin(beat)
	if _tick % 3 == 0:
		_wool.ruffle(24.0 * strong, 12.0 * sin(beat))
		_wool.dust(1, 60.0, speed.x, now)


func _follow(delta: float) -> void:
	_tick += 1
	if now.kind != _kind or (now.state == DEAD and _body.carries and now.progress >= SOLID):
		_dress()
	_feel_walls(delta)
	if now.state == DEAD:
		_give_way(delta)
	else:
		_stand(delta)
	_body.ridden = 1.0 if now.ridden else move_toward(_body.ridden, 0.0, 6.0 * delta)
	_body.lay(now.place, weights.at, _legs.feet)


func _feel_walls(delta: float) -> void:
	if absf(speed.x) < 1.0 and since > delta and _tick % 16 > 0:
		return
	var way := now.facing
	var wall := probe.wall_at(now.place + Vector2(0.0, -14.0), way * 44.0)
	_room = absf(wall - now.place.x)
	# a cracked block it runs through is behind its front already
	if _room < Ram.HALF_WIDTH - 1.0:
		_room = INF
	_legs.wall = now.place.x + _room * way if _room < INF else INF
	_room_behind = absf(probe.wall_at(now.place + Vector2(0.0, -14.0), way * -30.0) - now.place.x)
	var ahead := Vector2(_room_behind, _room) if way > 0.0 else Vector2(_room, _room_behind)
	_body.walls = Vector2(now.place.x - ahead.x, now.place.x + ahead.y)


func _stand(delta: float) -> void:
	var look := weights.at[Weight.FACE].x
	weights.keep(Weight.WITHERS, now.facing, _room - 12.0, -11.0)
	weights.keep(Weight.RUMP, -now.facing, _room_behind - 12.0, -11.0)
	weights.keep(Weight.HEAD, now.facing, _room - maxf(SKULL_LONG * cos(look) + 1.0, 11.5), -maxf(6.4, SKULL_LONG * sin(look) + 2.6))
	_legs.stand(now, Vector2(weights.at[Weight.TURN].y, weights.at[Weight.LATE].x), speed.x, moment, delta)


func _crash(way: float) -> void:
	weights.rate[Weight.FACE].x += 7.0
	weights.rate[Weight.RUMP] += Vector2(way * 60.0, -120.0)
	_wool.ruffle(70.0, 14.0 * way)
	_wool.dust(9, 70.0, speed.x, now)


func _crushed() -> void:
	weights.rate[Weight.WITHERS].y += 120.0
	weights.rate[Weight.RUMP].y += 100.0
	weights.rate[Weight.HEAD].y += 260.0
	weights.rate[Weight.HAIR] += Vector2(dice.randf_range(-3.0, 3.0), -12.0)
	_wool.press(60.0, now.look.x)
	_wool.dust(12, 80.0, speed.x, now)


func _give_way(delta: float) -> void:
	var lay := _fall.lies
	_fall.step(now, since, _room - SKULL_LONG * cos(weights.at[Weight.FACE].x) - 1.0, delta)
	_legs.give_way(now, delta)
	if _fall.lies and not lay:
		_dress()
