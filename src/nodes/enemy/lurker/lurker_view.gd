class_name LurkerView
extends CreatureView

enum Whim { SLIP, TWITCH, LOLL }

const Weight := LurkerBody.Weight
const GROWN := LurkerChain.GROWN
const FREE := LurkerChain.FREE
const HANGING: Array[StringName] = [&"LURKING", &"WINDUP", &"SPENT"]
const PAUSES: PackedVector2Array = [Vector2(4.0, 9.0), Vector2(1.4, 5.0), Vector2(5.0, 11.0)]
## from its place to each hand, the one that has grown in is on either side
const HANDS := 4.75
const HAND_WIDE: PackedFloat32Array = [4.0, 3.0]
const CARRIED := 14.0
const NOTICES := 300.0
const TURNS := 10.0
## share of the warning after which it does not turn any more
const DECIDED := 0.6
## how fast a shot falls once it is seen (px/s)
const FALLS := 100.0
const SPITS := 0.06
const LUNGE := 3.0
const NECK := 8.5
const CROWN := 4.2
const STIRS := 0.2
const DEEP := 300.0
const PUSHED := 70.0
## caught harder than this its hands feel it (px/s)
const JOLTS := 40.0
## share of its shots after which the tired hand tears off
const TEARS := 0.5

var _hands: Array[Grip] = []
var _chain: LurkerChain
var _body: LurkerBody
var _whims: Whims
var _side := 1.0
var _drift := Vector2.ZERO
var _shot := 0.0
## seconds by one hand
var _hangs := 0.0
var _gropes_at := 0.4
var _tears := false
var _stirred := 0.0


func _sense() -> void:
	var lurker := _host as LurkingEnemy
	var weapon := lurker.weapon
	var player := lurker.get_player()
	now.place = lurker.global_position
	now.state = lurker.fsm.current_state.state_name
	now.progress = 0.0
	now.angle = 0.0
	now.noticed = false
	if player == null:
		return
	now.look = player.global_position + Vector2(0.0, -16.0) - now.place
	now.noticed = lurker.vision.notices_player() and now.look.length() < NOTICES
	if not lurker.is_hanging():
		return
	var across := now.look.x
	if weapon.is_winding_up():
		now.state = &"WINDUP"
		now.progress = weapon.windup_progress()
		var fall := sqrt(2.0 * maxf(now.look.y, 1.0) / weapon.shot_gravity)
		across += player.velocity.x * (weapon.windup_left() + fall)
		now.angle = Vector2(across / fall, FALLS).angle()
	elif not weapon.is_loaded():
		now.state = &"SPENT"
		now.progress = weapon.cooldown_progress()
	if absf(across) > TURNS and now.progress < DECIDED:
		now.facing = signf(across)


func _begin() -> void:
	if _body == null:
		_hands = [Grip.new(probe, HAND_WIDE[GROWN]), Grip.new(probe, HAND_WIDE[FREE])]
		_chain = LurkerChain.new()
		_whims = Whims.new(dice, PAUSES)
		_body = LurkerBody.new(figure)
	_side = 1.0 if int(now.place.x) >> 3 & 1 else -1.0
	_hold_on()
	weights.goals[Weight.HEAD].x *= now.facing
	weights.goals[Weight.TURN].x = now.facing
	weights.settle()
	_chain.hang(_hands, weights.at[Weight.ARMS])
	_stirred = 0.0 if _mood() == &"LURKING" else 1.0
	figure.stand_out(_stirred)


func _state_changed(was: StringName) -> void:
	if was not in HANGING and now.state in HANGING:
		_hold_on()
	_tears = now.state == &"SPENT" and dice.randf() < TEARS


func _mood() -> StringName:
	if now.state not in HANGING:
		return &"ASTRAY"
	return &"WATCH" if now.state == &"LURKING" and now.noticed else now.state


func _aim(delta: float) -> void:
	var goals := weights.goals
	var turn := weights.at[Weight.TURN].x
	var chest := _chain.speed_of(LurkerChain.CHEST, delta)
	weights.rate[Weight.HEAD] -= chest - _drift
	weights.rate[Weight.TURN].y -= (chest.x - _drift.x) * 0.02
	_drift = chest
	goals[Weight.TURN].x = now.facing
	if now.noticed and moment.heed > 0.0:
		var to := now.look + now.place - _chain.points[LurkerChain.CHEST]
		goals[Weight.FACE].x = lerpf(goals[Weight.FACE].x, clampf(atan2(to.y, absf(to.x)), -0.4, 1.35), moment.heed)
	goals[Weight.HEAD].x *= turn
	if now.state != &"WINDUP":
		goals[Weight.LATE].x = 0.0
	match now.state:
		&"LURKING":
			_fidget(delta)
		&"WINDUP":
			_shot = now.angle
			_press_mouth(goals, smoothstep(0.2, 0.6, now.progress))
		&"SPENT":
			if since < SPITS:
				goals[Weight.FACE].x = atan2(sin(_shot), absf(cos(_shot)))
				_press_mouth(goals, 1.0)
				goals[Weight.HEAD] += Vector2.from_angle(_shot) * LUNGE


## its mouth goes to where the shot starts
func _press_mouth(goals: PackedVector2Array, share: float) -> void:
	var mouth := LurkerBody.MOUTH.rotated(goals[Weight.FACE].x) * Vector2(now.facing, 1.0)
	goals[Weight.HEAD] = goals[Weight.HEAD].lerp(now.place - mouth - _chain.points[LurkerChain.CHEST], share)


func _fidget(delta: float) -> void:
	if _hands[FREE].holds and _whims.due(Whim.SLIP, delta):
		_slip(0.3, 0.9)
	if _whims.due(Whim.TWITCH, delta):
		var leg := dice.randi_range(LurkerChain.KNEE_FORE, LurkerChain.FOOT_HIND)
		_chain.push(leg, Vector2(dice.randf_range(-40.0, 40.0), dice.randf_range(-34.0, 0.0)), delta)
	if _whims.due(Whim.LOLL, delta):
		weights.rate[Weight.FACE] += Vector2(dice.randf_range(-3.4, 2.0), dice.randf_range(0.0, 3.0))
		weights.rate[Weight.HEAD].x += dice.randf_range(-16.0, 16.0)


func _hold_head() -> void:
	var head := weights.at[Weight.HEAD].limit_length(NECK)
	var highest := _hands[GROWN].position.y + CROWN - _chain.points[LurkerChain.CHEST].y
	if head.y < highest:
		head.y = highest
		weights.rate[Weight.HEAD].y = maxf(weights.rate[Weight.HEAD].y, 0.0)
	weights.at[Weight.HEAD] = head


func _follow(delta: float) -> void:
	var at := weights.at
	_mind_hands(delta)
	var near := (at[Weight.TURN].x * _side + 1.0) * 0.5
	var breath := Vector2.ONE * at[Weight.LATE].y * 0.6
	var arms := Vector2(lerpf(at[Weight.ARMS].y, at[Weight.ARMS].x, near), lerpf(at[Weight.ARMS].x, at[Weight.ARMS].y, near)) - breath
	if now.noticed and now.look.length_squared() < PUSHED * PUSHED:
		_chain.shove(now.place + now.look)
	var braced := now.state == &"WINDUP" or now.state == &"SPENT" and since < SPITS
	var caught := _chain.swing(_hands, arms, braced, at[Weight.LEGS] * Vector2(now.facing, 1.0), delta)
	if caught > JOLTS:
		weights.rate[Weight.ARMS] += Vector2.ONE * caught * 0.4
		_crumble(GROWN, 2)
		if _tears and _hands[FREE].holds:
			_slip(0.5, 1.0)
		_tears = false
	if moment.still:
		_chain.hush()
	_hold_head()
	if not _hands[FREE].holds and _hands[FREE].found <= 0.0:
		_hands[FREE].position = _chain.points[FREE]
	_body.lay(_chain.points, at, _hands, _side)
	_stir(delta)


## it hides while it waits, and stands out from the moment it stirs
func _stir(delta: float) -> void:
	var stirred := move_toward(_stirred, 0.0 if _mood() == &"LURKING" else 1.0, delta / STIRS)
	if stirred != _stirred:
		_stirred = stirred
		figure.stand_out(_stirred)


func _mind_hands(delta: float) -> void:
	if now.state not in HANGING:
		for i in 2:
			_hands[i].hold_air(now.place + Vector2(_hand_at(i), -CARRIED))
		return
	var free := _hands[FREE]
	for hand in _hands:
		hand.ride()
	if free.holds:
		return
	_hangs += delta
	var sudden := now.state == &"WINDUP"
	if _hangs < _gropes_at and not sudden:
		return
	if free.found <= 0.0:
		free.look_for(now.place.x + _hand_at(FREE) + dice.randf_range(-1.5, 1.5), now.place)
	if free.feel(delta / (0.09 if sudden else 0.5), 0.0 if sudden else 1.0):
		_crumble(FREE, 2)


func _slip(least: float, most: float) -> void:
	_hands[FREE].let_go()
	_hangs = 0.0
	_gropes_at = dice.randf_range(least, most)
	_crumble(FREE, 3)


func _hold_on() -> void:
	for i in 2:
		_hands[i].take(now.place.x + _hand_at(i), now.place)


func _hand_at(i: int) -> float:
	return HANDS * _side * (-1.0 if i == GROWN else 1.0)


func _crumble(hand: int, count: int) -> void:
	var from := _hands[hand].position + Vector2(0.0, 1.0)
	var under := probe.cast(from, from + Vector2(0.0, DEEP))
	var lands := from.y + DEEP if under == null else under.point.y
	for i in count:
		skin.crumbs.drop(from + Vector2(dice.randf_range(-3.0, 3.0), 0.0), Vector2(dice.randf_range(-12.0, 12.0), 0.0), 0.8, lands)
