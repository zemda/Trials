class_name WalkingHouse
extends Node2D

# a near foot came down in his row
signal stamped(x: float)
# any foot, 1 in his row at a trot
signal trod(force: float)
signal ducked
signal leapt
signal woke
signal went_under
signal knelt
signal trembled
signal called

const GROUP := &"walking_houses"
const BESIDE := 160.0
const HALF_VIEW := 413.0
# nearer than this the roof carries
const HERE := 12.0
const EDGE_TIME := 0.22
const CALM := 1.6
const HEAVY := 0.3
const GOES_OUT := 0.7
# s its windows are out, it heard but it cannot
const FLICKER := 0.16
const STAMP := Vector2(34.0, 62.0)
const SAG := 2.5
const THUD := 30.0
# how hard it treads at a stroll and in another row
const STROLLS := 0.7
const BESIDE_HIM := 0.6
# from more than 9 t up
const HARD_FALL := 530.0
const RIDER_REACH := 3.0
# before and behind the side faces of the ground
const DECK := 1 << 10
const HERE_Z := -2
const BEHIND_Z := -4
const BEFORE_Z := 3
# from row to row
const CROSSES := 150.0
# px aside and down in its sleep
const BREATH := Vector2(0.0, 7.0)
const TURNS := Vector2(20.0, -17.0)
# s at rest, then nobody has to watch it settle
const SETTLED := 2.0
# one that stands back: how much smaller than its row makes it, the share of its light that is gone, px of fog before it
const BACK_SIZE := 0.85
const BACK_DIM := 0.67
const BACK_HAZE := 420.0
# the light that stays while it walks to a bell
const HEARD := 0.5

@export var build: HouseBuild
## px behind the play plane
@export var row := 0.0
## its middle stays between these x
@export var pasture := Vector2.ZERO
## 0 waits for a bell
@export var stroll := 56.0
@export var trot := 150.0
@export var gathers := 190.0
## seconds at a bell
@export var patience := 1.4
## moves him on while he is in the air over it, for a house at speed
@export var takes_along := false
## it gallops on this land and stands still in the picture
@export var land: SlidingLand
## goes back to where it came from when no bell calls it any more
@export var returns := false
## stands until it is set off, a bell still calls it
@export var held := false
## knelt and dark until a ring reaches it or it is set off
@export var asleep := false
## only rings of this emblem are heard, painted on its door
@export var emblem: Emblem
## no steps and no legs in the picture
@export var swims := false
## one that swims has the water up to its floor, and its legs when it stands up
@export var wades := false
## goes between the legs of others, nobody makes room for it and it for nobody
@export var slips_past := false
## gives way under a hard landing or a slam
@export var ducks := true
## stiff knees only give way under a slam
@export var stiff := false
## share its windows are darker by until a bell reaches it, at 1 its sign is dark too
@export var dim := 0.0
## degrees it leans back
@export var lean := 0.0
## in the picture it is further away, hazy and dim until it comes into his row
@export var stands_back := false
## px its ridge lies under the water once it has gone under and its windows shine on, 0 it is gone
@export var glows_on := 0.0

static var _herd: Array[WalkingHouse] = []
# he stands on it, or stood there last
static var _mount: WalkingHouse = null

# x along the row, y behind the play plane
var at := Vector2.ZERO
var velocity := Vector2.ZERO
var gait: HouseGait
# px over where it walks, for what sits or floats
var lift := 0.0:
	set(value):
		if value != lift:
			_still = 0.0
		lift = value
# neither window nor edge is lit
var blackout := false
# share of its windows that burn, they go out from behind
var lit := 1.0
# degrees more than it leans anyway
var tilt := 0.0

var _start := Vector2.ZERO
var _goal := Vector2.ZERO
var _called := false
var _heard := false
var _crosses := false
var _bolts := false
var _led := false
# inside it, x from the middle and y under the ridge
var _floors: Array[Rect2] = []
var _waits := 0.0
var _edge := 0.0
var _flare := 0.0
var _flicker := 0.0
var _fresh := true
var _carries := false
var _fall := 0.0
var _sink := RigSpring.new(1.9, 0.42)
var _heave := HouseHeave.new()
var _pose := HousePose.new()
var _held := false
var _still := 0.0
var _swum := 0.0
# x from, to and the top y of what its near feet stand on
var _stones := Vector3.ZERO

@onready var _deck: StaticBody2D = $Deck
@onready var _deck_shape: CollisionShape2D = $Deck/CollisionShape2D
@onready var _figure: HouseFigure = $Figure


func _init() -> void:
	# the player is carried before he moves
	process_physics_priority = -10
	add_to_group(GROUP)
	add_to_group(BellWave.HEARERS)
	add_to_group(SlamShockwave.RECEIVERS)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(GuidePlayback.WATCHERS)


func _enter_tree() -> void:
	_herd.append(self)


func _exit_tree() -> void:
	_herd.erase(self)
	if _mount == self:
		_mount = null


func _ready() -> void:
	_start = Vector2(global_position.x, row)
	gait = HouseGait.new(build.hips, build.depth)
	gait.foot_down.connect(_on_foot_down)
	_heave.woke.connect(woke.emit)
	_lay_stones()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(build.deck.y - build.deck.x, _deck_shape.shape.get_rect().size.y)
	_deck_shape.shape = shape
	_deck_shape.position = Vector2((build.deck.x + build.deck.y) * 0.5, shape.size.y * 0.5)
	_figure.build_as(build, global_position.y, wades or not swims, null if emblem == null or dim >= 1.0 else emblem.art)
	if glows_on > 0.0:
		_heave.under = build.top() + glows_on
		_figure.glow_under_water()
	reset()
	_show()


func reset() -> void:
	at = _start
	velocity = Vector2.ZERO
	_called = false
	_heard = false
	_crosses = false
	_bolts = false
	_led = false
	lift = 0.0
	blackout = false
	lit = 1.0
	tilt = 0.0
	_waits = 0.0
	_held = held
	_still = 0.0
	_goal = _start if returns else Vector2(pasture.y, row)
	if _mount == self:
		_mount = null
	_sink.snap(0.0)
	_heave.reset(asleep)
	_flare = 0.0
	_flicker = 0.0
	_edge = float(row < HERE and not asleep)
	if land == null:
		gait.plant(at)
	else:
		_fall_into_step()
	_place()
	# it keeps its last picture until he is back
	_figure.hold()
	_fresh = true


## stands in its row at x from now on
func settle(x: float) -> void:
	_start.x = x
	reset()


func _physics_process(delta: float) -> void:
	# nothing about it changes then, so it may be left out whoever looks
	if _still >= SETTLED and not _figure.visible and not _fresh and not _in_view():
		return
	_walk(delta)
	if swims:
		_swum += delta
	else:
		gait.step(_on_land(), velocity + Vector2(_land_speed(), 0.0), delta)
	_sink.step(SAG * gait.in_the_air(), delta)
	_heave.step(delta)
	_place()
	_edge = move_toward(_edge, float(is_here() and not _crosses and not _heave.sleeps()), delta / EDGE_TIME)
	_flare = move_toward(_flare, -1.0, delta / GOES_OUT) if _heave.stays_down() else maxf(_flare * exp(-CALM * delta), minf(_keeps_lit(), _flare + delta))
	_flicker = maxf(_flicker - delta, 0.0)
	_still = _still + delta if _rests() else 0.0
	_show()


static func water() -> float:
	return _herd[0].global_position.y if not _herd.is_empty() else 0.0


static func mount() -> WalkingHouse:
	return _mount


static func dismount() -> void:
	_mount = null


func is_here() -> bool:
	return _mount == self or absf(at.y - HouseRows.row) < HERE


# false when there is no room
func cross() -> bool:
	var to := 0.0 if _goal.y > 0.0 else HouseRows.BEHIND
	if absf(at.y - _goal.y) > HouseRows.HALF or not HouseRoom.is_free(self, _herd, to):
		return false
	_goal.y = to
	_crosses = true
	_still = 0.0
	return true


func flicker() -> void:
	_flicker = FLICKER
	_still = 0.0


func wake() -> void:
	if _heave.sleeps():
		_flare = 1.0
		_still = 0.0
		_heave.wake()


func set_off() -> void:
	_held = false
	if _heave.sleeps():
		_heave.wake()
	_still = 0.0


# a near foot, for a house that stands
func stamp(side: int, time: float) -> void:
	_still = 0.0
	gait.stamp(gait.feet[side], time)


func bolt(x: float) -> void:
	_still = 0.0
	_goal.x = x
	_called = true
	_bolts = true
	_waits = patience


# to where its leader is, a house that bolts does not listen
func heel(x: float) -> void:
	if not _bolts:
		_still = 0.0
		_goal.x = x
		_called = true
		_waits = patience


# somebody else moves it for this tick
func lead(x: float, delta: float) -> void:
	velocity = Vector2((x - at.x) / delta, 0.0)
	at.x = x
	_goal.x = x
	_led = true
	_still = 0.0


func deck_height() -> float:
	return _deck.global_position.y


# a part of the house, x from the middle and y under the ridge
func add_shape(part: Rect2) -> CollisionShape2D:
	var box := RectangleShape2D.new()
	box.size = part.size
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.position = part.get_center()
	_deck.add_child(shape)
	return shape


# he can stand on it and is carried
func add_floor(part: Rect2, one_way := true) -> CollisionShape2D:
	_floors.append(part)
	var shape := add_shape(part)
	shape.one_way_collision = one_way
	shape.one_way_collision_margin = 14.0
	return shape


# the ridge stops and goes on, what shuts the gap is a floor of its own
func open_roof(from: float, to: float) -> void:
	var box := _deck_shape.shape as RectangleShape2D
	box.size.x = from - build.deck.x
	_deck_shape.position.x = build.deck.x + box.size.x * 0.5
	var rest := add_shape(Rect2(to, 0.0, build.deck.y - to, box.size.y))
	rest.one_way_collision = true
	rest.one_way_collision_margin = 14.0


## stands there now, nobody sees how it came
func put(x: float) -> void:
	at.x = x
	velocity = Vector2.ZERO
	gait.plant(_on_land())
	_place()
	_still = 0.0
	_fresh = true


## comes back to x from now on, and goes there now
func move_home(x: float) -> void:
	_start.x = x
	run_home()


func run_home() -> void:
	bolt(_start.x)
	_crosses = _crosses or _goal.y != _start.y
	_goal.y = _start.y


func slammed(_feet: Vector2) -> void:
	if ducks and _rider() != null:
		duck()


func duck() -> void:
	_still = 0.0
	if _heave.duck():
		ducked.emit()


## breathes under him
func sigh() -> void:
	_sigh_by(BREATH)


func turn_over() -> void:
	_sigh_by(TURNS)


func _sigh_by(by: Vector2) -> void:
	if _heave.sigh(by):
		_still = 0.0
		trembled.emit()


func leap() -> void:
	_still = 0.0
	_heave.leap()
	leapt.emit()


func go_under() -> void:
	_still = 0.0
	if _heave.drown():
		went_under.emit()


func kneel() -> void:
	if not _heave.stays_down():
		_still = 0.0
		_heave.kneel()
		knelt.emit()


func is_gone() -> bool:
	return _heave.is_drowned()


# how bright its windows burn, none while the fog hides it
func shines() -> float:
	return modulate.a * lit * (1.0 + minf(_flare, 0.0))


func walks_on(from: float, to: float, top: float) -> void:
	_stones = Vector3(from, to, top)
	_lay_stones()


# side 0 or 1, the feet he can meet
func near_foot(side: int) -> HouseFoot:
	return gait.feet[side] if is_here() else null


func is_seen() -> bool:
	return _figure.visible


# x from the middle, y down from the ridge
func on_picture(spot: Vector2) -> Transform2D:
	return _figure.on_roof(spot)


func ring_passes(from: Vector2, _was: float, now: float, what: BellWave.Call) -> bool:
	if _heave.stays_down() or not visible or Vector2(at.x - from.x, at.y).length() >= now:
		return false
	if what.emblem != emblem:
		return true
	_flare = 1.0
	_still = 0.0
	if what.span != Vector2.ZERO and (at.x < what.span.x or at.x > what.span.y):
		return true
	# waking is all it does with this one
	if _heave.sleeps():
		wake()
		return true
	if not _bolts and absf(at.x - from.x) < what.reach:
		_goal = Vector2(from.x + what.beside, _goal.y if is_nan(what.row) else what.row)
		_called = true
		_heard = true
		_waits = patience
	return true


func _walk(delta: float) -> void:
	if _led:
		_led = false
		return
	if _heave.holds_still():
		return
	var way := Vector2(HouseRoom.fitting(self, _herd, _goal.x), _goal.y) - at
	var far := way.length()
	var pace := (trot if _called else (0.0 if _held else stroll)) * (1.0 - HEAVY * clampf(gait.drag - 0.4, 0.0, 1.0))
	if _waits > 0.0 and far < 4.0:
		_bolts = false
		_waits -= delta
		if _waits <= 0.0:
			_called = false
			_heard = false
			_goal = _start if returns else Vector2(pasture.y, _goal.y)
	if _crosses:
		velocity.x = move_toward(velocity.x, _speed_for(way.x, pace), gathers * delta)
		velocity.y = move_toward(velocity.y, _speed_for(way.y, CROSSES), gathers * delta)
		_crosses = absf(way.y) > 0.5
	else:
		velocity = velocity.move_toward(Vector2.ZERO if far < 0.5 else way / far * _speed_for(far, pace), gathers * delta)
	at += velocity * delta


func _keeps_lit() -> float:
	return HEARD if _heard and velocity != Vector2.ZERO else 0.0


func _rests() -> bool:
	if land != null or velocity != Vector2.ZERO or _crosses or gait.in_the_air() > 0 or not _heave.is_still():
		return false
	return _heave.sleeps() or (not _called and (_held or stroll == 0.0 or absf(_goal.x - at.x) < 0.5))


func _lay_stones() -> void:
	if gait == null or _stones.y <= _stones.x:
		return
	gait.ground = _on_stones
	gait.plant(at)
	for side in 2:
		_figure.leg_before_him(gait.feet[side], side)


# the near feet are those in the play plane of its row
func _on_stones(place: Vector2) -> float:
	var near := is_equal_approx(fposmod(place.y, HouseRows.BEHIND), 0.0)
	return global_position.y - _stones.z + HousePainter.BED if near and place.x > _stones.x and place.x < _stones.y else 0.0


func _in_view() -> bool:
	var center := DepthPlane.view_center(get_viewport())
	return absf(center.x - at.x) * HousePainter.size_at(at.y + _back_by(_back())) < HALF_VIEW + build.half() + BESIDE


# 1 a whole row behind him
func _back() -> float:
	return clampf((at.y - HouseRows.eye()) / HouseRows.BEHIND, 0.0, 1.0) if stands_back else 0.0


func _back_by(share: float) -> float:
	return (HousePainter.EYE + HouseRows.BEHIND) * (1.0 / BACK_SIZE - 1.0) * share


func _fall_into_step() -> void:
	const TICK := 1.0 / 60.0
	const TICKS := 60
	var step := Vector2(land.speed * TICK, 0.0)
	gait.plant(_on_land() - step * TICKS)
	for i in range(TICKS - 1, -1, -1):
		gait.step(_on_land() - step * i, step / TICK, TICK)
	_sink.snap(0.0)


func _on_land() -> Vector2:
	return at if land == null else at + Vector2(land.gone, 0.0)


func _land_speed() -> float:
	return 0.0 if land == null else land.speed


func _speed_for(way: float, most: float) -> float:
	return 0.0 if absf(way) < 0.5 else signf(way) * minf(most, sqrt(1.7 * gathers * absf(way)))


func _place() -> void:
	var rider := _rider()
	if rider != null and not _carries:
		_sink.velocity += THUD
		if ducks and not stiff and _fall > HARD_FALL:
			duck()
	var player := GameManager.get_player()
	_fall = player.velocity.y if player != null else 0.0
	_carries = rider != null
	if _carries:
		_mount = self
	var was := _deck.global_position
	global_position.x = at.x
	_deck.position.y = _sink.value - _heave.value - lift - build.top()
	_deck.force_update_transform()
	if rider != null:
		rider.global_position += _deck.global_position - was
	elif has_over() and (takes_along or _is_inside(player.body_rect())):
		player.global_position.x += _deck.global_position.x - was.x
	_deck.collision_layer = DECK if is_here() else 0


func carries() -> bool:
	return _carries


# he hops on it and was on no other since
func has_over() -> bool:
	var player := GameManager.get_player()
	if _mount != self or player == null or player.is_dead or player.is_hooked():
		return false
	var body := player.body_rect()
	var under := 0.0
	for part in _floors:
		under = maxf(under, part.position.y)
	return body.end.y < _deck.global_position.y + under + RIDER_REACH and (_is_over(body, build.deck) or _is_inside(body))


func _is_over(body: Rect2, span: Vector2) -> bool:
	return body.end.x > at.x + span.x and body.position.x < at.x + span.y


# between the ridge and a floor under it, or just above that floor
func _is_inside(body: Rect2) -> bool:
	var feet := body.end.y - _deck.global_position.y
	return _floors.any(func(part: Rect2) -> bool: return part.position.y > 0.0 and feet > RIDER_REACH and feet < part.position.y + RIDER_REACH and _is_over(body, Vector2(part.position.x, part.end.x)))


func _stands_on(body: Rect2) -> bool:
	var feet := body.end.y - _deck.global_position.y
	if absf(feet) < RIDER_REACH and _is_over(body, build.deck):
		return true
	return _floors.any(func(part: Rect2) -> bool: return absf(feet - part.position.y) < RIDER_REACH and _is_over(body, Vector2(part.position.x, part.end.x)))


func _rider() -> Player:
	if not is_here():
		return null
	var player := GameManager.get_player()
	if player == null or player.is_dead or not player.is_on_floor():
		return null
	return player if _stands_on(player.body_rect()) else null


# the world stands still under a guide, but its camera goes on
func follow_guide(figure: Node2D) -> void:
	var frame := get_tree().process_frame
	frame.connect(_show)
	figure.tree_exiting.connect(_unfollow.bind(frame))


func _unfollow(frame: Signal) -> void:
	frame.disconnect(_show)


func _show() -> void:
	var seen := _in_view()
	if seen != _figure.visible or _fresh:
		_figure.visible = seen
		_figure.restart()
		_fresh = false
	if not seen:
		return
	_figure.modulate = modulate
	var before := HouseRows.eye() - at.y
	_figure.z_index = BEFORE_Z if before > HouseRows.HALF else (HERE_Z if before > -build.depth * 0.5 else BEHIND_Z)
	_pose.at = at
	_pose.at.x += _heave.aside()
	_pose.sink = _sink.value - _heave.value - lift
	_pose.edge = 0.0 if blackout else _edge
	var back := _back()
	_pose.flare = -1.0 if blackout or _flicker > 0.0 else _flare - maxf(dim, BACK_DIM * back) * (1.0 - absf(_flare))
	_pose.dark = _heave.dark()
	_pose.lit = lit
	_pose.slant = deg_to_rad(lean + tilt)
	if wades:
		_pose.take_feet(gait, _start.x - at.x, lift)
		_pose.swum = _swum
		_pose.wake = clampf(-lift / build.stands, 0.0, 1.0)
	else:
		_pose.take_feet(gait, _on_land().x - at.x, maxf(_heave.value + lift, 0.0))
	_pose.push_back(_back_by(back))
	_pose.haze = BACK_HAZE * back
	_pose = _figure.capture(_pose)


func _on_foot_down(foot: HouseFoot) -> void:
	if foot.at.z < build.depth * 0.5 and is_here():
		stamped.emit(foot.at.x)
	var pace := clampf((velocity.length() + _land_speed()) / trot, 0.0, 1.0)
	_sink.velocity += lerpf(STAMP.x, STAMP.y, pace)
	trod.emit(lerpf(STROLLS, 1.0, pace) * (1.0 if is_here() else BESIDE_HIM))
