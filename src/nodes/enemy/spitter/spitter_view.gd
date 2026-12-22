class_name SpitterView
extends CreatureView

enum Whim { GAG, SHIFT, ROLL }

const Weight := SpitterBody.Weight
const Part := SpitterBody.Part
const NECK: PackedInt32Array = [Weight.LOW, Weight.MID, Weight.HIGH, Weight.HEAD]
const PAUSES: PackedVector2Array = [Vector2(3.0, 6.0), Vector2(5.0, 11.0), Vector2(1.6, 4.5)]
## from its place to its feet
const FEET := Vector2(0.0, 7.0)
const HIS_CHEST := Vector2(0.0, -16.0)
## it does not turn for less than that beside it (px, px/s)
const TURNS := 12.0
const AIRY := 0.04
const LANDS := 150.0
## so long after a shot its neck still flies (s)
const THROWS := 0.2
## running it notices a wall so much earlier (s)
const RUSHES := 0.1
## how far ahead of it its beak finds the ground (px)
const PECKS_AT := 14.0

var _body: SpitterBody
var _neck: SpitterNeck
var _legs: SpitterLegs
var _gut := SpitterGut.new()
var _strike := SpitterStrike.new()
var _room: SpitterRoom
var _mess: SpitterMess
var _whims: Whims
var _fall: SpitterFall
var _seat := Vector2.ZERO
var _whips := false
## how long it is off the ground and how fast it came down (s, px/s)
var _air := 0.0
var _falls := 0.0
## how fast it was when it died
var _thrown := Vector2.ZERO


func _ready() -> void:
	super()
	if _host is Spitter:
		(_host as Spitter).died.connect(_on_died)


func _sense() -> void:
	if _stays:
		return
	var spitter := _host as Spitter
	var weapon := spitter.weapon
	var player := spitter.get_player()
	var hunts := player != null and spitter.fsm.current_state.state_name == &"CHASING"
	var across := spitter.velocity.x
	now.place = spitter.global_position
	now.on_floor = spitter.is_on_floor()
	if weapon.is_winding_up():
		if now.state != &"WINDUP" or weapon.windup_progress() < SpitterStrike.FROM:
			now.look = weapon.expected_launch()
		now.state = &"WINDUP"
		now.progress = weapon.windup_progress()
		now.noticed = true
		across = now.look.x
	else:
		now.state = &"SPENT" if not weapon.is_loaded() else &"WATCH" if hunts else &"IDLE"
		now.progress = weapon.cooldown_progress() if now.state == &"SPENT" else 0.0
		now.noticed = hunts
		if hunts:
			now.look = player.global_position + HIS_CHEST - now.place
			if absf(across) < SpitterLegs.WALKS:
				across = now.look.x
	if absf(across) > TURNS:
		now.facing = signf(across)


func _begin() -> void:
	var way := now.facing
	_fall = null
	if now.state == DEAD:
		_lie_down(way)
	_seat = now.place + FEET
	if _body == null:
		_body = SpitterBody.new(figure)
		_neck = SpitterNeck.new()
		_legs = SpitterLegs.new(probe, dice)
		_whims = Whims.new(dice, PAUSES)
		_room = SpitterRoom.new(probe)
		_mess = SpitterMess.new(skin.crumbs, probe, dice)
	_gut = SpitterGut.new()
	_whips = false
	if now.state == &"SPENT":
		_gut.empty()
	_place_goals(Vector2(way, way), Vector2.ZERO)
	weights.goals[Weight.TURN] = Vector2(way, way)
	weights.settle()
	weights.at[Weight.BELLY] += weights.at[Weight.BODY]
	_legs.plant(_seat, way)
	_body.take(_seat, weights.at)
	_neck.swing(_body.chest, _seat, weights)
	if _fall != null:
		_fall.put_down(_body.chest)
	figure.fade(_fall != null)


## it died out of sight, so it lies there already, on the ground below when it was in the air
func _lie_down(way: float) -> void:
	_fall = SpitterFall.new(way, probe)
	_fall.lies = true
	var down := SpitterFall.grounded(now.place, probe)
	if down.is_finite():
		now.place = down
		_last = down
	_pick()
	_wish(0.0)


func _mood() -> StringName:
	if now.state == DEAD:
		return &"STRUCK" if _fall != null and _fall.stands(since) else DEAD
	if now.state == &"WINDUP":
		return now.state
	if _air > AIRY:
		return &"AIR"
	if _runs() and (now.state != &"SPENT" or since > THROWS):
		return &"DRAG" if now.state == &"SPENT" else &"RUN"
	var feeds := _gut.mood()
	return now.state if feeds.is_empty() else feeds


func _runs() -> bool:
	return absf(speed.x) > SpitterLegs.WALKS


func _step_phase() -> float:
	return _legs.phase if _legs != null else 0.0


func _state_changed(was: StringName) -> void:
	_whips = _whips and now.state == &"SPENT"
	_gut.gagged = INF
	_gut.gulp = -1.0
	if now.state == &"SPENT" and was == &"WINDUP":
		_gut.empty()
	elif now.state == DEAD:
		_choke()
		_fall = SpitterFall.new(now.facing, probe)
		if _air > 0.0:
			_fall.fly_on(_thrown)
		weights.rate[Weight.HEAD] += Vector2(-now.facing * 160.0, -120.0)
		weights.rate[Weight.FACE] = Vector2(-16.0, 10.0)


## its own shot is in its beak
func _choke() -> void:
	_gut.lump = 1.0
	_body.lay_lump(_neck.joints[SpitterNeck.LINKS])
	figure.cut_part(Part.LUMP)
	figure.cut_part(Part.CORE)


## a pose becomes goals: turned its way, and what hangs on the body goes with it
func _place_goals(turn: Vector2, lag: Vector2) -> void:
	var goals := weights.goals
	goals[Weight.BODY].x *= turn.y
	goals[Weight.BELLY].x *= turn.y
	for i in NECK.size():
		var far := (i + 1.0) / NECK.size()
		var goal := goals[NECK[i]]
		goals[NECK[i]] = Vector2(goal.x * lerpf(turn.y, turn.x, far), goal.y) + lag * (1.0 - far)
	goals[Weight.GUT].x = _gut.full


func _aim(delta: float) -> void:
	var goals := weights.goals
	var at := weights.at
	if now.state == DEAD:
		_place_goals(Vector2.ONE * now.facing, Vector2.ZERO)
		goals[Weight.TURN] = Vector2.ONE * now.facing
		goals[Weight.BELLY] += at[Weight.BODY] if _fall.stands(since) else goals[Weight.BODY]
		goals[Weight.GUT].x = SpitterFall.BURSTS if _fall.stands(since) else 0.1
		return
	var heads := signf(now.look.x) if now.noticed and absf(now.look.x) > TURNS and not _runs() else now.facing
	if now.noticed and moment.heed > 0.0:
		_heed(goals)
	_room.draw_up(goals, moments.of(&"WALL")[0], now.place + FEET, heads, maxf(speed.x * heads, 0.0) * RUSHES)
	goals[Weight.TURN] = Vector2(heads, now.facing)
	_place_goals(at[Weight.TURN], at[Weight.BODY] - goals[Weight.BODY] * Vector2(at[Weight.TURN].y, 1.0))
	goals[Weight.BELLY] += at[Weight.BODY]
	if now.state == &"IDLE" or now.state == &"WATCH":
		_fidget(delta)


func _heed(goals: PackedVector2Array) -> void:
	var to := now.look - FEET - weights.at[Weight.HEAD]
	var up := clampf(atan2(to.y, maxf(absf(to.x), 8.0)), -1.2, 0.8) * moment.heed
	goals[Weight.FACE].x += up
	goals[Weight.HEAD] += Vector2(1.6, 2.4) * up


func _fidget(delta: float) -> void:
	if now.state == &"IDLE" and _whims.due(Whim.GAG, delta):
		_gut.gagged = 0.0
	if _whims.due(Whim.ROLL, delta):
		weights.rate[Weight.STONES] += Vector2(dice.randf_range(-22.0, 22.0), dice.randf_range(-16.0, 6.0))
		weights.rate[Weight.GUT].y += dice.randf_range(-0.9, 0.9)
	if not _legs.going and _whims.due(Whim.SHIFT, delta):
		_legs.shift(dice.randi_range(0, 1), dice.randf_range(-1.8, 1.8), _seat)


func _follow(delta: float) -> void:
	var at := weights.at
	if now.state == DEAD and _fall.is_up():
		now.place = _fall.sink(now.place, since, delta)
	_seat = now.place + FEET
	_air = 0.0 if now.on_floor else _air + delta
	if now.state == DEAD and _fall.is_up():
		_legs.fly(_body.body, now.facing, speed, delta)
	elif now.state == DEAD:
		if _fall.step(weights, _legs, _seat, since, delta):
			_hit_ground()
	elif _air > AIRY:
		_falls = speed.y
		_legs.fly(_body.body, now.facing, speed, delta)
	else:
		if now.on_floor and _falls > LANDS:
			_mess.burst(_seat, 6, 9.0, 60.0)
		_falls = 0.0
		_legs.ride()
		_legs.stand(_seat, at[Weight.TURN].y, speed.x, moment.spread, delta)
	_body.hang(weights)
	_body.ground = _seat.y if now.on_floor else INF
	_body.take(_seat, at)
	_bend_neck(delta)
	_digest(delta)
	_body.lay(at, -weights.rate[Weight.LEAN].x * 0.05, _neck, _legs.feet)
	_show_lump()


func _bend_neck(delta: float) -> void:
	if now.state == DEAD:
		if _fall.bend_neck(_neck, _body.chest, _seat, weights, since, delta):
			figure.fade(true)
			_mess.burst(Vector2(_neck.joints[SpitterNeck.LINKS].x, _seat.y), 4, 6.0, 45.0)
		return
	if _whips and now.state == &"SPENT" and not _strike.fly(_seat, delta):
		_whips = false
		_strike.kick(weights)
	elif not _whips and now.state == &"WINDUP" and now.progress >= SpitterStrike.FROM:
		_whips = true
		_strike.begin(now.look, _seat + weights.at[Weight.HEAD] - _body.chest, weights.at[Weight.FACE].x, now.facing)
	if _whips:
		_strike.lead(_neck, _body.chest, _seat, weights, now.progress, delta)
	elif _room.hold_up(weights, _seat, _head_way()):
		_neck.follow(_body.chest, _seat, weights, _seat + weights.at[Weight.HEAD])
	else:
		_neck.swing(_body.chest, _seat, weights)
	var skull := _neck.joints[SpitterNeck.LINKS]
	var free := _room.squeeze(_body.chest, skull, weights.at[Weight.FACE].x, _head_way())
	if free != skull:
		_neck.follow(_body.chest, _seat, weights, free)


func _head_way() -> float:
	return 1.0 if weights.at[Weight.TURN].x >= 0.0 else -1.0


## what it swallowed on its way up and down
func _digest(delta: float) -> void:
	match now.state:
		&"WINDUP":
			_gut.climb(now.progress)
		&"SPENT":
			if not _whips:
				_eat()
			_mess.drip(_beak(SpitterStrike.HOOK), since, delta)
		DEAD:
			_gut.lump = clampf(1.0 - since / SpitterFall.SWALLOWS, 0.0, 1.0)
		_:
			if _gut.gag(delta):
				_take_in()
	if _whips:
		_gut.fling(_strike.share(now.progress))


func _eat() -> void:
	var was := _gut.gulp
	var landed := _gut.eat(now.progress, since / maxf(now.progress, 0.01))
	if was < 0.0 and _gut.gulp >= 0.0:
		var ahead := _seat + Vector2(PECKS_AT * now.facing, -4.0)
		_gut.pecks = probe.cast(ahead, ahead + Vector2(0.0, 8.0)) != null
	if _gut.hits(was) and not _runs():
		_mess.burst(Vector2(_beak(SpitterStrike.HOOK).x, _seat.y), 2, 2.0, 80.0)
	if landed:
		_take_in()


## it lands in the belly and all that is in there makes room
func _take_in() -> void:
	weights.rate[Weight.GUT].y += 6.0
	weights.rate[Weight.BELLY].y += 70.0
	weights.rate[Weight.STONES] += Vector2(dice.randf_range(-40.0, 40.0), 30.0)
	weights.rate[Weight.BODY].y += 26.0


func _beak(far: float) -> Vector2:
	return _neck.joints[SpitterNeck.LINKS] + Vector2(far, 1.0).rotated(weights.at[Weight.FACE].x) * Vector2(_head_way(), 1.0)


## mint from the first sign of the warning until the shot is out of the beak
func _show_lump() -> void:
	var inside := _gut.lump
	var place := _neck.throat(inside, _body.belly)
	if _whips:
		place = place.lerp(_beak(SpitterStrike.MOUTH), _strike.mouthful(now.progress))
	figure.show_part(Part.LUMP, inside > 0.06 and inside < 0.99)
	_body.lay_lump(place)
	figure.show_part(Part.CORE, _whips or now.state == &"WINDUP" or now.state == DEAD and _fall.stands(since))


func _hit_ground() -> void:
	weights.rate[Weight.GUT].y += 7.0
	_mess.burst(_seat, 8, 12.0, 70.0)


## its host is freed in this tick
func _on_died() -> void:
	if skin == null:
		return
	_sense()
	_thrown = (_host as Spitter).velocity
	now.state = DEAD
	now.progress = 0.0
	now.on_floor = now.on_floor or SpitterFall.grounded(now.place, probe).is_finite()
	_stay_here()
