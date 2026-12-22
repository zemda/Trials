class_name WispView
extends CreatureView

enum Kind { LOCKED = 1, STUNG = 2 }
enum Whim { BLINK, BUBBLE }

const Weight := WispBody.Weight
## seconds between two of the same whim, and how long they take
const PAUSES: PackedVector2Array = [Vector2(1.6, 5.0), Vector2(1.2, 4.2)]
const BLINK := 0.13
const RISES := 0.9
const FAR := 400.0
## its water feels him from here on (px)
const FEELS := 280.0
## how long it knows of him until its bell leans too (s), and how far
const LATE := Vector2(0.25, 0.8)
const LEANS := 0.26
## how far its water leans when he is close and when he is far, and how it swells meanwhile
const WATER_LEANS := Vector2(0.8, 0.34)
const SWELLS := Vector2(0.12, 2.7)
const LOOKS := 1.3
## what a stroke does to bell and skirt, and how far it throws it as it hovers and as it swims (px)
const SQUEEZE := Vector2(-0.18, 0.15)
const SKIRT_SQUEEZE := Vector2(-0.46, 0.08)
const THROWS := Vector2(2.4, 6.0)
## from these shares of its way home on it glides, then stands up
const GLIDES := 0.86
const STANDS_UP := 0.84
## share of its rest after which it leaves for home
const LEAVES := 0.86
## nearer than this home is no direction (px)
const AT_HOME := 10.0
## how much it holds its arms straight: it hovers, swims home, aims and darts
const HOLDS: PackedFloat32Array = [0.035, 0.09, 0.3, 0.45]
const LOSES := 18.0
## how near a wall is what it hit (px), and how long it stays flat there (s)
const HITS := 14.0
const STICKS := 0.12
## the middle of a flat one off the wall
const FLAT := 3.2
## how far it sinks to lie on a floor, and how high above it the middle of a bell lies that is as large as drawn (px)
const LIES := 12.0
const ABOVE := 6.6
const ROOM_TICKS := 4
## how far it draws its water to it, on its way and at home (px)
const DRINKS := Vector2(24.0, 400.0)
## share of what is missing to its line it turns in a tick, once that stands
const STEADIES := 0.4
const WITHDRAWS := 0.1

var _body: WispBody
var _arms: WispArms
var _drops: WispDrops
var _whims: Whims
var _stroke: WispStroke
var _room := WispRoom.new()
var _line := Vector2.UP
var _lost_at := Vector2.ZERO
## the way off what it hit, zero for nothing, and where it touched it
var _wall := Vector2.ZERO
var _hit_at := Vector2.ZERO
## seconds since it noticed him
var _knows := 0.0
var _blinked := INF


func _sense() -> void:
	var wisp := _host as Wisp
	now.place = wisp.global_position
	now.state = wisp.state_name()
	now.progress = wisp.fsm.current_state.progress()
	now.kind = (Kind.LOCKED if wisp.aim_locked else 0) | (Kind.STUNG if wisp.hit_player else 0)
	now.noticed = true
	match now.state:
		&"AIM", &"DASH":
			now.look = wisp.aim_direction * FAR
		&"RECOVER", &"RETURN":
			now.look = wisp.home - now.place
		_:
			var target := wisp.get_target()
			now.look = wisp.target_point(target) - now.place if target != null else Vector2.ZERO
			now.noticed = target != null and now.look.length_squared() < FEELS * FEELS


func _mood() -> StringName:
	if now.state == &"AIM" and now.kind & Kind.LOCKED:
		return &"LOCKED"
	return &"SPLAT" if _sticks() else now.state


func _begin() -> void:
	if _body == null:
		_body = WispBody.new(figure)
		_arms = WispArms.new(dice)
		_drops = WispDrops.new(skin, sheet, dice)
		_whims = Whims.new(dice, PAUSES)
		_stroke = WispStroke.new(dice)
	_wall = Vector2.ZERO
	_line = now.look.normalized() if now.noticed else Vector2.UP
	_lost_at = now.place
	_knows = 0.0
	weights.goals[Weight.TURN].x = _heading()
	weights.goals[Weight.OFF] = Vector2.ZERO
	weights.goals[Weight.WATER].x = 0.0
	weights.goals[Weight.FACE] = Vector2.ZERO
	weights.settle()
	_drops.all_in()
	_feel_room()
	_body.sting = 0.0
	_body.take(now.place, weights.at)
	_arms.hang(_body.rim, _room)


func _state_changed(was: StringName) -> void:
	_feel_room()
	match now.state:
		&"DASH":
			_lost_at = now.place
		&"RECOVER":
			_stop()
		&"HOVER":
			_arms.slow(0.5)
			if was == &"AIM":
				# giving up puts it back to the middle of its rise
				weights.at[Weight.OFF] -= speed * get_physics_process_delta_time()


func _feel_room() -> void:
	if now.state == &"DASH":
		_room.clear()
	else:
		_room.feel(probe, now.place, now.place + now.look if now.state == &"RETURN" else now.place)


## against a wall, against him or at the end of its way
func _stop() -> void:
	var hit := probe.cast(now.place, now.place + _line * HITS)
	_wall = Vector2.ZERO
	_arms.slow(0.55)
	if hit != null:
		_wall = hit.normal
		_hit_at = hit.point
	elif now.kind & Kind.STUNG:
		_wall = -_line
		_hit_at = now.place + _line * WispBody.TOP
	if _wall == Vector2.ZERO:
		_drops.spill(_body.middle + _line * WispBody.TOP, _line)
		return
	_drops.burst(_hit_at, _wall)
	weights.at[Weight.SIZE] = Vector2(1.5, FLAT / WispBody.TOP)
	weights.at[Weight.OFF] = _hit_at + _wall * FLAT - now.place


func _sticks() -> bool:
	return now.state == &"RECOVER" and since < STICKS and _wall != Vector2.ZERO


## where its crown wants to go, from upright
func _heading() -> float:
	var to := now.look
	match now.state:
		&"HOVER":
			return LEANS * clampf(to.x / 120.0, -1.0, 1.0) * smoothstep(LATE.x, LATE.y, _knows)
		&"RECOVER":
			if _sticks():
				to = -_wall
			elif now.progress < LEAVES or to.length() < AT_HOME:
				return 0.0
		&"RETURN":
			if now.progress > STANDS_UP or to.length() < AT_HOME:
				return 0.0
	return to.angle() + PI * 0.5


func _aim(delta: float) -> void:
	var goals := weights.goals
	var ahead := now.look.normalized() if now.noticed else Vector2.ZERO
	_knows = _knows + delta if now.noticed else 0.0
	if now.state == &"AIM" or now.state == &"DASH":
		_line = ahead
	_swim(delta)
	goals[Weight.SIZE] += SQUEEZE * _stroke.closed
	goals[Weight.SKIRT] += SKIRT_SQUEEZE * _stroke.closed
	goals[Weight.OFF] = _way_off(goals[Weight.OFF])
	_turn_to(Weight.TURN, _heading())
	_turn_to(Weight.WATER, _water_leans())
	goals[Weight.FACE] = ahead * LOOKS * goals[Weight.FACE].x


## the short way round
func _turn_to(which: Weight, angle: float) -> void:
	var from := weights.at[which].x
	weights.goals[which].x = from + angle_difference(from, angle)


func _swim(delta: float) -> void:
	if now.state == &"HOVER":
		_stroke.hover(now.progress)
	elif now.state == &"RETURN" and now.progress < GLIDES or now.state == &"RECOVER" and now.progress > LEAVES:
		_stroke.swim(delta)
	else:
		_stroke.rest()


## ahead and down as the moment has it, further ahead when a stroke throws it
func _way_off(off: Vector2) -> Vector2:
	if _sticks():
		return _hit_at + _wall * FLAT - now.place
	if now.state == &"RECOVER" and _lies():
		off.y = maxf(_down_to_floor(), 0.0)
	return _body.crown * (off.x + _stroke.thrown * (THROWS.x if now.state == &"HOVER" else THROWS.y)) + Vector2(0.0, off.y)


func _down_to_floor() -> float:
	return _room.high.y - now.place.y - ABOVE * weights.at[Weight.SKIRT].y


func _lies() -> bool:
	return _down_to_floor() < LIES and _body.crown.y < -0.5


## it is level, but it feels him before the bell does, and it is what he will be hit with
func _water_leans() -> float:
	if now.state == &"AIM" or now.state == &"DASH":
		return _line.angle() - PI * 0.5
	if now.state != &"HOVER" or not now.noticed:
		return 0.0
	var far := lerpf(WATER_LEANS.x, WATER_LEANS.y, minf(now.look.length() / FEELS, 1.0))
	return clampf(angle_difference(PI * 0.5, now.look.angle()), -1.0, 1.0) * far + SWELLS.x * sin(_knows * SWELLS.y)


func _follow(delta: float) -> void:
	if moment.still:
		weights.at[Weight.TURN].x = lerp_angle(weights.at[Weight.TURN].x, _heading(), STEADIES)
	if now.state == &"RECOVER" and Engine.get_physics_frames() % ROOM_TICKS == 0:
		_feel_room()
	if _sticks() and not now.kind & Kind.STUNG and probe.cast(_hit_at + _wall, _hit_at - _wall) == null:
		# what it hit broke
		_wall = Vector2.ZERO
	_body.take(now.place, weights.at)
	_body.keep_in(_room)
	_live(delta)
	_move_arms(delta)
	if now.state == &"DASH":
		while now.place.distance_squared_to(_lost_at) > LOSES * LOSES:
			_lost_at += _line * LOSES
			_drops.lose(_lost_at - _line * LOSES * 0.5, _line)
	if _drops.out > 0:
		_drink(delta)
	_body.lay(weights.at, _arms.at, WispDrops.COUNT - _drops.out)


func _move_arms(delta: float) -> void:
	var holds := HOLDS[0]
	var sinks := WispArms.SINKS
	match now.state:
		&"AIM":
			holds = 1.0 if moment.still else lerpf(HOLDS[0], HOLDS[2], smoothstep(0.0, 0.14, now.progress))
		&"DASH":
			holds = HOLDS[3]
		&"RETURN":
			holds = HOLDS[1]
		&"RECOVER":
			holds = HOLDS[1] if now.progress > LEAVES else 0.0
			sinks = WispArms.FALLS
	_arms.step(_body.rim, _room, holds, sinks, delta)


## the sting, and small things while nothing happens
func _live(delta: float) -> void:
	_blinked += delta
	_body.awake = 0.2 if _blinked < BLINK else 1.0
	_body.bubble = minf(_body.bubble + delta / RISES, 1.0)
	match now.state:
		&"HOVER":
			_body.sting = maxf(_body.sting - delta / WITHDRAWS, 0.0)
			if _whims.due(Whim.BLINK, delta):
				_blinked = 0.0
			if _whims.due(Whim.BUBBLE, delta):
				_body.bubble = 0.0
		&"AIM":
			_body.sting = smoothstep(0.04, 0.34, now.progress)
		&"DASH":
			_body.sting = 1.0
		_:
			_body.sting = 0.0


func _drink(delta: float) -> void:
	var reach := 0.0
	if now.state == &"RETURN":
		reach = DRINKS.x
	elif now.state == &"HOVER":
		reach = DRINKS.y
	if _drops.step(_body.middle, _room, reach, delta) > 0:
		weights.rate[Weight.WATER].x += dice.randf_range(-3.0, 3.0)
		weights.rate[Weight.SIZE] += Vector2(1.6, -1.0)
