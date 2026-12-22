class_name HoundView
extends CreatureView

enum Kind { KILLS = 1, CALLS = 2, BIT = 4 }
enum Whim { EAR, DREAM, TUG, SCRAPE }

const Weight := HoundBody.Weight
## seconds between two of the same whim
const PAUSES: PackedVector2Array = [Vector2(1.4, 4.2), Vector2(4.0, 9.0), Vector2(0.9, 2.4), Vector2(0.2, 0.9)]
## when in the cycle of its steps the back is longest
const OPENS := 0.46
const OPEN := Vector2(1.4, -2.6)
## how much of the way it flies its body leans into (px/s, share)
const LEANS := 0.55
## how near the floor chest, hips and skull come at most
const LOWEST: PackedFloat32Array = [-6.4, -5.4, -4.6]
const BRAKES := 0.24
## how far its rump and tail reach behind its hips (px)
const RUMP := 12.0
## how fast it gives way before a wall (px/s)
const GIVES_WAY := 420.0
## what is over chest, hips and head (px), how early (s) and how fast (px/s) it ducks, and how its ears lie then
const TOPS: PackedFloat32Array = [8.5, 7.5, 5.5]
const DUCKS := 0.1
const DIVES := 70.0
const FLAT := -1.5
## how fast he drives its body into its legs (px/s)
const PRESSED := 230.0
const SCRAPES := 5.0
## how far below its neck the rope finds a floor when it is put there (px)
const ROPE_FALLS := 30.0

var _build: HoundSheet
var _body: HoundBody
var _legs: HoundLegs
var _whims: Whims
var _room: HoundRoom
var _seat := Vector2.ZERO
var _nose := 0.0
## how far the whole body gives way before a wall (px)
var _aside := 0.0
var _tick := 0
var _dreams := INF
var _dream_long := 0.0
var _kind := -1


func _sense() -> void:
	var hound := _host as Hound
	var player := hound.target()
	var jump := hound.hunt.jump_at_hand(now.facing)
	now.place = hound.global_position
	now.facing = hound.facing
	now.on_floor = hound.is_on_floor()
	now.progress = hound.fsm.current_state.progress()
	now.state = _doing(hound)
	now.kind = (Kind.KILLS if hound.lethal else 0) | (Kind.CALLS if hound.calls() else 0) | (Kind.BIT if hound.has_bitten() else 0)
	now.noticed = player != null and not hound.is_asleep()
	if not now.noticed:
		return
	now.look = (jump.target if jump != null else player.global_position + Vector2(0.0, -16.0)) - now.place
	if jump != null and jump.launch_velocity.x != 0.0:
		now.facing = signf(jump.launch_velocity.x)


## what the hunt is made of
func _doing(hound: Hound) -> StringName:
	if not hound.is_hunting():
		return hound.state_name()
	if hound.hunt.skidding:
		return &"SKID"
	if hound.hunt.windup_progress() > 0.0:
		return &"GATHER"
	return &"PULL" if hound.hunt.unreachable and not hound.hunt.is_navigating() else &"HUNT"


func _mood() -> StringName:
	if not now.on_floor and now.state != &"LUNGE":
		return &"AIR"
	match now.state:
		&"HUNT":
			return &"RUN" if absf(speed.x) > HoundLegs.WALKS else &"STAND"
		&"WAKE":
			return &"CALL" if now.kind & Kind.CALLS else now.state
		&"RECOVER":
			return &"BRAKE" if absf(speed.x) > HoundLegs.WALKS else now.state
	return now.state


func _step_phase() -> float:
	return _legs.phase if _legs != null else 0.0


func _begin() -> void:
	var way := now.facing
	_build = sheet as HoundSheet
	_seat = now.place + Vector2(0.0, _build.above)
	if _legs == null:
		_room = HoundRoom.new(probe)
		_legs = HoundLegs.new(probe, dice, _build, _room)
		_whims = Whims.new(dice, PAUSES)
		_body = HoundBody.new(figure, _build, probe)
	_nose = _build.cuts[HoundBody.Part.SKULL].size.x - _build.pivots[HoundBody.Part.SKULL].x
	for i: int in [Weight.CHEST, Weight.HIPS, Weight.HEAD]:
		weights.goals[i] *= _build.size * Vector2(way, 1.0)
	weights.goals[Weight.TURN] = Vector2(way, way)
	weights.goals[Weight.LATE].x = way
	weights.settle()
	_beat = dice.randf()
	_aside = 0.0
	_room.ledge = INF
	_room.feel(now.place, way, 0.0)
	if now.state == &"SLEEP" or now.state == &"WAKE":
		_legs.lie(_seat, way)
	else:
		_legs.plant(_seat, way)
	_body.lift_rope(_seat, weights.at)
	_body.rope.lay(_body.knot(_seat, weights.at), Vector2(-way, 0.0), ROPE_FALLS)
	_dress()


func _state_changed(was: StringName) -> void:
	if now.state == &"RECOVER" and was == &"LUNGE":
		_body.rope.throw(Vector2(now.facing * 220.0, -170.0), get_physics_process_delta_time())
		_throw_grit(5, 90.0)
	elif now.state == &"RECOVER":
		_press_down()
	_dress()


## he landed on it
func _press_down() -> void:
	for i: int in [Weight.CHEST, Weight.HIPS, Weight.HEAD]:
		weights.rate[i].y += PRESSED
	weights.rate[Weight.FACE] += Vector2(-9.0, 5.0)


func _dress() -> void:
	_kind = now.kind
	_body.dress(_kind & Kind.KILLS != 0 and _kind & Kind.BIT == 0 and (now.state == &"CROUCH" or now.state == &"LUNGE"))


func _aim(delta: float) -> void:
	var goals := weights.goals
	var turn := weights.at[Weight.TURN]
	goals[Weight.TURN] = Vector2(-now.facing if now.state == &"SKID" else now.facing, turn.x)
	goals[Weight.LATE].x = turn.y
	if moment.state == &"RUN":
		var open := cos(TAU * (_legs.phase - OPENS))
		goals[Weight.CHEST].x += OPEN.x * open
		goals[Weight.HIPS].x += OPEN.y * open
		goals[Weight.BACK].x -= 0.4 * open
	elif not now.on_floor:
		_lean(goals)
	if now.noticed and moment.heed > 0.0:
		_heed(goals)
	if now.state == &"SLEEP":
		_dream(goals, delta)
	elif now.state == &"PULL":
		_tug(delta)
	if _whims.due(Whim.EAR, delta):
		weights.rate[Weight.EARS].x += dice.randf_range(6.0, 12.0) * (1.0 if dice.randf() < 0.5 else -1.0)
	goals[Weight.HIPS].x = maxf(goals[Weight.HIPS].x, -_room.ledge)
	goals[Weight.CHEST] *= _build.size * Vector2(turn.y, 1.0)
	goals[Weight.HIPS] *= _build.size * Vector2(weights.at[Weight.LATE].x, 1.0)
	goals[Weight.HEAD] *= _build.size * Vector2(turn.x, 1.0)
	var room := _room.headroom(_seat)
	if room < 1.0:
		goals[Weight.EARS] = Vector2(FLAT, minf(goals[Weight.EARS].y, room))
		goals[Weight.BACK].x = minf(goals[Weight.BACK].x, room)


## its body follows the way it flies, the skull stays on it
func _lean(goals: PackedVector2Array) -> void:
	var steep := atan2(speed.y, maxf(absf(speed.x), 90.0)) * LEANS
	var skull := goals[Weight.HEAD]
	for i: int in [Weight.CHEST, Weight.HIPS]:
		goals[i] = skull + (goals[i] - skull).rotated(steep)
	goals[Weight.FACE].x += steep * 0.7


func _heed(goals: PackedVector2Array) -> void:
	var to := now.look - weights.at[Weight.HEAD]
	var up := clampf(atan2(to.y, maxf(to.x * now.facing, 10.0)), -0.9 * _room.headroom(_seat), 0.7) * moment.heed
	goals[Weight.FACE].x += up
	goals[Weight.HEAD] += Vector2(-1.5, 2.0) * up


func _dream(goals: PackedVector2Array, delta: float) -> void:
	if _whims.due(Whim.DREAM, delta):
		_dreams = 0.0
		_dream_long = dice.randf_range(0.5, 1.1)
	if _dreams >= _dream_long:
		return
	_dreams += delta
	var strong := 4.0 * _dreams / _dream_long * (1.0 - _dreams / _dream_long)
	_legs.dream(_seat, now.facing, _dreams * TAU * 5.5, maxf(strong, 0.0))
	goals[Weight.FACE].y += 0.12 * strong * absf(sin(_dreams * 31.0))
	goals[Weight.CHEST].x += 0.8 * strong * sin(_dreams * 35.0)


## nobody holds the rope, still it is jerked back
func _tug(delta: float) -> void:
	var way := now.facing
	if _whims.due(Whim.SCRAPE, delta):
		_legs.shift(2 if dice.randf() < 0.6 else 0, -SCRAPES * way, _seat)
	if not _whims.due(Whim.TUG, delta):
		return
	weights.rate[Weight.CHEST] += Vector2(-way * 230.0, -90.0)
	weights.rate[Weight.HEAD] += Vector2(-way * 120.0, -150.0)
	weights.rate[Weight.HIPS].x -= way * 90.0
	weights.rate[Weight.FACE] += Vector2(-9.0, 5.0)
	_body.rope.throw(Vector2(-way * 160.0, -30.0), delta)


func _follow(delta: float) -> void:
	_tick += 1
	if now.kind != _kind:
		_dress()
	if now.state == &"SLEEP" and _tick % 2 == 0 and _dreams >= _dream_long:
		return
	_seat = now.place + Vector2(_aside, _build.above)
	_feel(delta)
	_hold(delta)
	_step(delta)
	_drag_rope(delta)
	_body.lay(_seat, weights.at, _legs.feet)


func _feel(delta: float) -> void:
	_room.feel(now.place, now.facing, weights.goals[Weight.HEAD].x + _nose * now.facing + speed.x * DUCKS)
	if not now.on_floor or absf(speed.x) > HoundLegs.WALKS:
		_room.ledge = INF
	elif since <= delta or _tick % 4 == 0:
		_room.feel_ledge(_seat, now.facing)
	var nose := now.place.x + weights.goals[Weight.HEAD].x + _nose * weights.at[Weight.TURN].x
	var rump := now.place.x + weights.goals[Weight.HIPS].x - RUMP * _build.size.x * weights.at[Weight.LATE].x
	var short := maxf(_room.walls.x - minf(nose, rump), 0.0) - maxf(maxf(nose, rump) - _room.walls.y, 0.0)
	_aside = move_toward(_aside, short if now.state != &"LUNGE" else 0.0, GIVES_WAY * delta)


## nothing of it goes into the floor, a wall or a ceiling, and the jaw is where it bites
func _hold(delta: float) -> void:
	var look := weights.at[Weight.FACE].x
	if now.state == &"LUNGE":
		weights.at[Weight.HEAD] = weights.goals[Weight.HEAD] - Vector2(_aside, 0.0)
		weights.rate[Weight.HEAD] = Vector2.ZERO
	var nose := _nose * cos(look) * weights.at[Weight.TURN].x
	_keep_in(Weight.CHEST, Vector2(6.0, 6.0), LOWEST[0])
	_keep_in(Weight.HIPS, Vector2(5.0, 5.0), LOWEST[1])
	_keep_in(Weight.HEAD, Vector2(maxf(-nose, 2.0), maxf(nose, 2.0)), LOWEST[2] - maxf(_nose * sin(look) * 0.8, 0.0))
	for i: int in [Weight.CHEST, Weight.HIPS, Weight.HEAD]:
		var highest := (_room.roofs.y if i == Weight.HIPS else _room.roofs.x) - _seat.y + TOPS[i]
		if weights.at[i].y < highest:
			weights.at[i].y = move_toward(weights.at[i].y, minf(highest, LOWEST[i]), DIVES * delta)
			weights.rate[i].y = maxf(weights.rate[i].y, 0.0)


## long is how far it reaches to the left and to the right of its weight
func _keep_in(which: int, long: Vector2, lowest: float) -> void:
	weights.keep(which, -1.0, _seat.x - _room.walls.x - long.x, lowest)
	weights.keep(which, 1.0, _room.walls.y - _seat.x - long.y, lowest)


func _step(delta: float) -> void:
	var at := weights.at
	var way := now.facing
	if not now.on_floor or now.state == &"LUNGE":
		_legs.fly(_seat + at[Weight.CHEST], _seat + at[Weight.HIPS], way, speed, now.state == &"LUNGE", delta)
	elif moment.state == &"BRAKE" or moment.state == &"SKID":
		_legs.brake(_seat, way, sin(PI * minf(since / BRAKES, 1.0)))
		if _tick % 2 == 0:
			_throw_grit(1, 50.0)
	elif now.state != &"SLEEP":
		_legs.stand(_seat, Vector2(at[Weight.TURN].y, at[Weight.LATE].x), speed.x, moment, delta)


func _drag_rope(delta: float) -> void:
	var rope := _body.rope
	var pulls := weights.at[Weight.ROPE].x
	rope.pull = Vector2(-now.facing, -0.35) * pulls if pulls > 1.0 else Vector2.ZERO
	_body.lift_rope(_seat, weights.at)
	if rope.step(_body.knot(_seat, weights.at), delta):
		_body.lay_rope()
	if moment.still:
		rope.hush()


func _throw_grit(count: int, hard: float) -> void:
	var foot := _legs.feet[2].position
	for i in count:
		skin.crumbs.drop(foot + Vector2(dice.randf_range(-3.0, 3.0), -0.5),
				Vector2(signf(speed.x) * dice.randf_range(0.2, 1.0) * hard, -dice.randf_range(0.3, 1.0) * hard), 0.45, _seat.y)
