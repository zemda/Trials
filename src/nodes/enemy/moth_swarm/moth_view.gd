class_name MothView
extends CreatureView

const Does := MothFlock.Does

## pairs: how wide the mass is and how much longer the way it flies, how fast it rolls and how fast light runs over it, where it turns to, how far it is closed
enum Weight { MASS, ROLL, HEAD, CLOSED }
enum Whim { BREATHES }

const PAUSES: PackedVector2Array = [Vector2(0.9, 1.7)]
## the clumps fill the mass, the single ones are its shell: px, share that is hollow
const FILLED := 16.5
const SHELL := 21.0
const HOLLOW := 0.7
## the mass has closed before he can be there, also when he runs: px/s, seconds of flight
const CLOSING := 290.0
const FLIES := 0.17
const KILLS := 20.0
## they do not go further ahead to a light than this (px)
const LEASH := 110.0
## so many go round him, and from how far off (px)
const ARMS := 12
const ROUND_HIM := Vector2(115.0, 40.0)
const FEET := 14.0
## how long the tail is (ticks)
const TAIL := 52
## seconds they stay over him, and until the last one has left the mass
const STAYS := 0.55
const FALLS_APART := 1.5
## they feel for the ground so far off, and keep off it, but the mass is never flatter than twice the last (px)
const FEELS := 70.0
const OFF := 4.0
const FLAT := 10.0
## pictures of their wings a second, at home and when they fly for him
const FLAPS := Vector2(24.0, 60.0)

var _swarm: Swarm
var _flock: MothFlock
var _picture: SwarmPicture
var _air := OpenAir.new(FEELS, OFF, FLAT)
## round the flame
var _lit := OpenAir.new(FEELS, OFF, FLAT)
var _whims: Whims
## where the middle was, a tick apart
var _path := PackedVector2Array()
var _tick := 0
var _inner := Basis.IDENTITY
var _outer := Basis.IDENTITY
var _ran := 0.0
var _flaps := 0.0
## the last it saw of him, and where he fell
var _seen := Vector2.ZERO
var _spot := Vector2.ZERO
var _over := 0.0


func _sense() -> void:
	var swarm := _host as MothSwarm
	now.place = swarm.global_position
	now.state = swarm.fsm.current_state.state_name
	var called := _is_called() and is_instance_valid(swarm.light)
	now.noticed = called or swarm.player_in_sight()
	if called:
		now.look = swarm.light.light_position() - now.place
	elif now.noticed:
		now.look = swarm.get_target().global_position + MothSwarm.CHEST - now.place


func live_in(home: CreatureSkin) -> void:
	super(home)
	_swarm = Swarm.new(sheet as SwarmSheet, dice)
	_swarm.fill(0, MothFlock.FILLING, FILLED)
	_swarm.fill(MothFlock.FILLING, MothFlock.DENSE, SHELL, HOLLOW)
	_flock = MothFlock.new(_swarm, dice, skin.crumbs)
	_picture = SwarmPicture.new(figure, sheet as SwarmSheet)
	_whims = Whims.new(dice, PAUSES)
	_path.resize(TAIL)


func _process(_delta: float) -> void:
	if _awake:
		_picture.blend(Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0)


func _mood() -> StringName:
	if _is_called():
		return &"CALLED"
	return &"HUNT" if now.noticed else &"LOOSE"


func _is_called() -> bool:
	return now.state == &"DRAWN" or now.state == &"ORBIT"


func _wants() -> MothFlock.Wants:
	if moment.state == &"LOOSE":
		return MothFlock.Wants.REST
	return MothFlock.Wants.LIGHT if moment.state == &"CALLED" else MothFlock.Wants.HIM


func _begin() -> void:
	var delta := get_physics_process_delta_time()
	weights.settle()
	weights.at[Weight.HEAD] = Vector2.RIGHT
	_over = 0.0
	_spot = now.place
	_path.fill(now.place)
	_air.feel_all(now.place, probe)
	_lit.feel_all(now.place + _flame(), probe)
	_flock.begin(_wants(), now.place, probe)
	_swarm.begin(delta)
	_move(delta)
	_swarm.settle()
	_flock.seat_the_landed()


func _moment_changed() -> void:
	if moment.state == &"LOOSE":
		# he was so near that it was they
		_over = STAYS if _seen.length() < KILLS + 10.0 else 0.0
		_spot = now.place + _seen
		_flock.fall_apart(_over, FALLS_APART)
	else:
		_seen = now.look
		_lit.feel_all(now.place + _flame(), probe)
		_flock.startle(_wants(), now.place + now.look, clampf((now.look.length() - KILLS) / CLOSING - FLIES, 0.05, 0.4))


func _aim(delta: float) -> void:
	if now.noticed:
		_seen = now.look
		weights.goals[Weight.HEAD] = now.look.normalized()
	else:
		weights.goals[Weight.HEAD] = speed.normalized() if speed != Vector2.ZERO else weights.at[Weight.HEAD]
	if moment.heed > 0.0 and _whims.due(Whim.BREATHES, delta):
		weights.rate[Weight.MASS] += Vector2(dice.randf_range(-3.0, -1.5), dice.randf_range(1.0, 3.0))


func _follow(delta: float) -> void:
	_tick += 1
	_over -= delta
	_path[_tick % TAIL] = now.place
	_air.feel(_tick, now.place, probe)
	_swarm.begin(delta)
	if moment.state == &"HUNT":
		_flock.send_round(ARMS if now.look.length() < ROUND_HIM.x else 0)
	elif moment.state == &"CALLED":
		_lit.feel(_tick, now.place + _flame(), probe)
		_flock.send_round(_swarm.size())
	elif speed == Vector2.ZERO:
		_flock.rest(now.place, probe, delta)
	_flock.step(delta)
	_move(delta)
	_flock.seat_the_landed()
	_draw_them(delta)


func _heading() -> Vector2:
	var head := weights.at[Weight.HEAD]
	return head.normalized() if head.length_squared() > 0.01 else Vector2.RIGHT


func _middle() -> Vector2:
	return _spot if _over > 0.0 else now.place


func _move(delta: float) -> void:
	var head := _heading()
	_roll(head, weights.at[Weight.ROLL].x * delta)
	var shape := _shape(head)
	_swarm.gather(_flock.who(Does.FILLS), _middle(), shape * _inner, _air)
	_swarm.gather(_flock.who(Does.GATHERS), _middle(), shape * _outer, _air)
	_swarm.circle(_flock.who(Does.DANCES), now.place, Vector2(3.0, 4.0), Vector2(54.0, 48.0), 1.0, _air)
	_swarm.stream(_flock.who(Does.STREAMS), _path, _tick % TAIL, head, 11.0, 3.4, _tick * 0.07, _air)
	if moment.state == &"CALLED":
		_swarm.circle(_flock.who(Does.SURROUNDS), now.place + _flame(), Vector2(9.0, 8.0), Vector2(36.0, 27.0), 3.0, _lit)
	else:
		var near := smoothstep(ROUND_HIM.x, ROUND_HIM.y, _seen.length())
		_swarm.surround(_flock.who(Does.SURROUNDS), _spot if _over > 0.0 else now.place + _seen, (-_seen).angle(), PI * lerpf(0.4, 0.97, near), lerpf(50.0, 29.0, near), FEET)
	_swarm.land(_flock.who(Does.LANDS))


## those on this side of it go his way, those behind come back
func _roll(head: Vector2, angle: float) -> void:
	var sways := sin(_tick * 0.013) * 0.5
	var axis := Vector3(-head.y + head.x * sways, head.x + head.y * sways, 0.5 * cos(_tick * 0.017)).normalized()
	_outer = _outer.rotated(axis, angle).orthonormalized()
	_inner = _inner.rotated(axis, angle * 0.6).orthonormalized()


func _shape(head: Vector2) -> Basis:
	var wide := weights.at[Weight.MASS].x
	var longer := head * weights.at[Weight.MASS].y * wide
	return Basis(Vector3(wide + longer.x * head.x, longer.x * head.y, 0.0), Vector3(longer.y * head.x, wide + longer.y * head.y, 0.0), Vector3.BACK)


func _flame() -> Vector2:
	return now.look.limit_length(LEASH)


func _draw_them(delta: float) -> void:
	_ran += weights.at[Weight.ROLL].y * delta
	_flaps += delta * (FLAPS.x if moment.state == &"LOOSE" else FLAPS.y)
	figure.light.move(_middle())
	if _flock.is_reseated:
		_flock.is_reseated = false
		_picture.seat(_flock.up)
	var room := Rect2(now.place, Vector2.ZERO).grow(100.0).expand(_path[(_tick + 1) % TAIL]).grow(10.0)
	if now.noticed:
		room = room.merge(Rect2(now.place + _flame(), Vector2.ZERO).grow(56.0))
	elif since < STAYS + FALLS_APART + 1.0:
		room = room.merge(Rect2(_spot, Vector2.ZERO).grow(70.0))
	_picture.lay(_swarm, now.place, _middle(), Vector2.ZERO if _over > 0.0 else speed * delta, weights.at[Weight.CLOSED].x, _heading(), _flaps, _ran, room)
