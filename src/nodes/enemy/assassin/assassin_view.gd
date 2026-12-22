class_name AssassinView
extends CreatureView

enum Whim { BLINK, LISTEN, LOOKS_UP, GIVES }

const Weight := AssassinBody.Weight
const Part := AssassinBody.Part
const PAUSES: PackedVector2Array = [Vector2(1.6, 5.0), Vector2(5.0, 11.0), Vector2(3.5, 8.0), Vector2(1.1, 2.6)]
const BLINKS := 0.09
const LISTENS := 1.9
const LOOKS := 0.8
## its feet are that far below the middle of its hit shape (px)
const SOLE := 5.0
## a step of kind for the reach of its blast (px)
const REACH_STEP := 16.0
## how far he is when it begins to hold the heart out to him, and when its arms are straight (px)
const NEAR := Vector2(120.0, 52.0)
const ARMS := 13.0
## from its chest to where they begin
const HOLDS := Vector2(0.0, 1.4)
## the pull of one beat (px/s), and how much of it gets through
const TUG := Vector2(85.0, -30.0)
const PULLS: Dictionary[StringName, float] = {&"IDLE": 0.12, &"WANDER": 0.3, &"RUN": 1.0}
const PULL := 0.45
const WAKES := Vector2(260.0, -120.0)
const STARTLED := 0.35
## its eyes are wide again when he is that close (px)
const LONGS := 72.0
## from the middle of its head: half its face, and as low as its eyes go (px)
const FACE := Vector2(4.0, 2.2)
## so far before its face a heart begins to go under it (px)
const DUCKS := 5.0
## sideways room heart, head and chest need (px)
const ROOM: PackedFloat32Array = [5.5, 6.0, 3.5]
const FEELS := 22.0
const REACHES := 12.5
## seconds the heart is still there, only light
const FLASH := 0.045
## seconds on the floor until its eyes sink, shut, and it goes dark
const ENDS: PackedFloat32Array = [0.3, 0.9, 1.1]

var _body: AssassinBody
var _heart: AssassinHeart
var _fuse: AssassinFuse
var _legs: AssassinLegs
var _whims: Whims
var _fall: AssassinFall
var _shards: AssassinShards
var _seat := Vector2.ZERO
var _eyes := Part.EYES
var _shut := 0.0
var _listens := 0.0
var _looks_up := 0.0
var _gives := false
## seconds since it noticed him
var _knows := 0.0


func _sense() -> void:
	if _stays:
		return
	var assassin := _host as Assasin
	var player := assassin.get_player()
	now.place = assassin.global_position
	now.progress = assassin.fsm.current_state.progress()
	now.kind = roundi(assassin.blast_radius / REACH_STEP)
	if assassin.has_burst():
		now.state = DEAD
		now.on_floor = true
		return
	now.state = assassin.state_name()
	now.on_floor = assassin.is_on_floor()
	now.noticed = player != null and now.state != &"IDLE" and assassin.vision.notices_player()
	if now.noticed:
		now.look = player.global_position - now.place
	if absf(assassin.velocity.x) > AssassinLegs.WALKS:
		now.facing = signf(assassin.velocity.x)
	elif now.noticed and absf(now.look.x) > 4.0:
		now.facing = signf(now.look.x)


func _mood() -> StringName:
	if now.state == DEAD or now.state == &"EXPLODE":
		return now.state
	if not now.on_floor:
		return &"LEAP" if speed.y < 0.0 else &"LAND"
	if absf(speed.x) > AssassinLegs.WALKS:
		return &"RUN" if now.state == &"CHASING" else &"WANDER"
	if now.state == &"CHASING":
		return &"OFFER" if _gives or _distance() < NEAR.x else &"KEEP"
	return &"IDLE" if now.state == &"IDLE" else &"KEEP"


func _step_phase() -> float:
	return _legs.phase if _legs != null else 0.0


func _distance() -> float:
	return now.look.length() if now.noticed else INF


func _begin() -> void:
	# out of sight and back, it does not burst twice
	if now.state == DEAD and _fall != null:
		return
	var way := now.facing
	_seat = now.place + Vector2(0.0, SOLE)
	for i in AssassinBody.PLACES:
		weights.goals[i].x *= way
	weights.goals[Weight.RAGS] *= way
	weights.goals[Weight.TURN] = Vector2(way, way)
	weights.settle()
	if _body == null:
		_body = AssassinBody.new(figure)
		_heart = AssassinHeart.new(figure)
		_fuse = AssassinFuse.new(figure)
		_legs = AssassinLegs.new(probe, dice)
		_whims = Whims.new(dice, PAUSES)
	_beat = dice.randf()
	_heart.start(dice.randf())
	_legs.ahead = moment.spread
	_legs.start(_seat, way)
	_fall = null
	_shards = null
	_body.limp = false
	_knows = 0.0
	_fuse.out()
	figure.show_part(Part.HEART, true)
	for i in AssassinShards.COUNT:
		figure.show_part(Part.SHARD + i, false)
	_body.take(_seat, weights.at, _legs)
	if now.state == DEAD:
		_burst()


func _state_changed(was: StringName) -> void:
	if now.state == DEAD:
		_burst()
	elif now.state == &"CHASING" and (was == &"IDLE" or was == &"WANDER"):
		_knows = 0.0
		_gives = true
		weights.rate[Weight.HEART] += WAKES * Vector2(now.facing, 1.0)
		weights.rate[Weight.HEAD].y -= 60.0


func _burst() -> void:
	var delta := get_physics_process_delta_time()
	_fuse.out()
	_fall = AssassinFall.new(_body, weights, now.facing, delta)
	_shards = AssassinShards.new(figure, _body.heart, now.facing, now.kind * REACH_STEP, _seat.y, skin.crumbs, dice)
	_heart.burst()
	for i in AssassinShards.COUNT:
		figure.show_part(Part.SHARD + i, true)


func _aim(delta: float) -> void:
	var goals := weights.goals
	if now.state == DEAD:
		_fall.aim(goals)
		return
	_knows = _knows + delta if now.noticed else 0.0
	var turn := weights.at[Weight.TURN]
	goals[Weight.TURN] = Vector2(now.facing, now.facing)
	if now.noticed and moment.heed > 0.0:
		_reach(goals)
	if moment.state == &"IDLE":
		_sit(goals, delta)
	elif now.state == &"CHASING" and _whims.due(Whim.GIVES, delta):
		_gives = not _gives
	if _beats(delta) and not moment.still:
		_tug(PULLS.get(moment.state, PULL))
	_look_out(delta)
	goals[Weight.HIPS].x *= turn.y
	goals[Weight.CHEST].x *= turn.y
	goals[Weight.HEAD].x *= turn.x
	goals[Weight.HEART].x *= now.facing
	goals[Weight.RAGS] *= turn.y


func _beats(delta: float) -> bool:
	if now.state == &"EXPLODE":
		var flash := _fuse.burn(now.progress, now.place + Vector2(0.0, SOLE))
		_heart.swell(_fuse.flashes)
		return flash
	_heart.race(now, _distance())
	return _heart.step(delta)


func _reach(goals: PackedVector2Array) -> void:
	var to := now.look - Vector2(0.0, SOLE) - goals[Weight.CHEST]
	var there := Vector2(maxf(to.x * now.facing, absf(to.y) * 0.3), to.y).normalized()
	goals[Weight.EYES] += Vector2(0.6, 0.9) * there * moment.heed
	var near := clampf(inverse_lerp(NEAR.x, NEAR.y, to.length()), 0.0, 1.0) * moment.heed
	goals[Weight.HEART] = goals[Weight.HEART].lerp(goals[Weight.CHEST] + HOLDS + there * ARMS, near)
	goals[Weight.CHEST] += there * Vector2(1.4, 0.8) * near
	goals[Weight.HEAD] += there * Vector2(1.6, 0.4) * near


func _sit(goals: PackedVector2Array, delta: float) -> void:
	_listens -= delta
	_looks_up -= delta
	if _whims.due(Whim.LISTEN, delta) and _looks_up <= 0.0:
		_listens = LISTENS
	if _whims.due(Whim.LOOKS_UP, delta) and _listens <= 0.0:
		_looks_up = LOOKS
	if _listens > 0.0:
		goals[Weight.HEAD] += Vector2(2.0, 1.4)
		goals[Weight.NOD].x += 0.5
	elif _looks_up > 0.0:
		goals[Weight.HEAD] += Vector2(-1.4, -1.8)
		goals[Weight.NOD].x -= 0.3
		goals[Weight.EYES] += Vector2(0.4, -0.7)


func _tug(share: float) -> void:
	weights.rate[Weight.HEART] += TUG * Vector2(now.facing, 1.0) * share
	weights.rate[Weight.CHEST].x += TUG.x * 0.3 * now.facing * share
	weights.rate[Weight.HEAD].y -= 26.0 * share


func _look_out(delta: float) -> void:
	_shut -= delta
	if _whims.due(Whim.BLINK, delta):
		_shut = BLINKS
	if now.state == &"EXPLODE":
		_open(Part.EYES_SHUT if moment.still else Part.EYES_WIDE)
	elif _shut > 0.0 or _listens > 0.3 and now.state == &"IDLE":
		_open(Part.EYES_SHUT)
	elif now.noticed and (_knows < STARTLED or _distance() < LONGS):
		_open(Part.EYES_WIDE)
	elif moment.state == &"IDLE" and _looks_up <= 0.0 or moment.state == &"KEEP":
		_open(Part.EYES_LOW)
	else:
		_open(Part.EYES)


func _open(picture: Part) -> void:
	if picture == _eyes:
		return
	_eyes = picture
	figure.wear(Part.EYES, picture)


func _follow(delta: float) -> void:
	if now.state == DEAD:
		_lie(delta)
		return
	_seat = now.place + Vector2(0.0, SOLE)
	_keep_out()
	_hold(Weight.HEAD, AssassinBody.NECK)
	_hold(Weight.HEART, REACHES)
	var sits := moment.state == &"IDLE"
	if now.on_floor:
		if not sits:
			_clear_face()
		_legs.ahead = moment.spread if sits else 0.0
		_legs.stand(_seat, weights.at[Weight.TURN].y, speed.x, 0.0 if sits else moment.spread, delta)
	else:
		_legs.fly(_seat + weights.at[Weight.HIPS], now.facing, speed, delta)
	_body.take(_seat, weights.at, _legs)
	_body.lay()


func _hold(which: int, long: float) -> void:
	var chest := weights.at[Weight.CHEST]
	weights.at[which] = chest + (weights.at[which] - chest).limit_length(long)


## what passes before its face passes under the eyes
func _clear_face() -> void:
	var half := _heart.half()
	var away := weights.at[Weight.HEART] - weights.at[Weight.HEAD]
	var over := clampf((half.x + FACE.x - absf(away.x)) / DUCKS, 0.0, 1.0)
	weights.at[Weight.HEART].y = minf(weights.at[Weight.HEART].y + maxf(half.y + FACE.y - away.y, 0.0) * over, -half.y)


func _keep_out() -> void:
	var way := now.facing
	var wall := probe.wall_at(_seat + Vector2(0.0, weights.at[Weight.HEART].y), FEELS * way)
	_legs.wall = probe.wall_at(_seat + Vector2(0.0, -4.0), FEELS * way) if absf(speed.x) > AssassinLegs.WALKS else INF
	if is_inf(wall):
		return
	var room := (wall - _seat.x) * way
	weights.keep(Weight.HEART, way, room - ROOM[0], -4.0)
	weights.keep(Weight.HEAD, way, room - ROOM[1], 0.0)
	weights.keep(Weight.CHEST, way, room - ROOM[2], 0.0)


func _lie(delta: float) -> void:
	_shards.blow(probe, since, _seat.y, skin.crumbs, dice)
	_shards.step(probe, delta)
	if since > FLASH:
		figure.show_part(Part.HEART, false)
	_fall.step(probe, delta)
	_fall.pose(_body, weights.at)
	_body.lay()
	var eyes := Part.EYES_WIDE if _fall.down < ENDS[0] else Part.EYES_LOW if _fall.down < ENDS[1] else Part.EYES_SHUT
	_open(eyes if _body.crown == 0.0 else (eyes + AssassinBody.LYING) as Part)
	if not _fall.lies:
		# it may slide off an edge late, it is not left hanging in the air
		since = minf(since, SETTLES * 0.9)
	elif _fall.down > ENDS[2]:
		figure.fade(true)
