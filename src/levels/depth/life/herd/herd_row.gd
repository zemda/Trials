class_name HerdRow
extends WaterPlane

const BESIDE := 90.0

## px after which the row comes again
@export var length := 2600.0
@export var builds: Array[HouseBuild] = []
## x of each of them, spread by the dice when empty
@export var stands := PackedFloat32Array()
@export var first := 0.0
@export var speed := 42.0
## keeps up with the land that slides by under it
@export var gallops := false
## times as far as a house near by it hears a bell
@export var hears := 1.0
@export var dice := 1
@export_range(1, 6) var ticks_per_picture := 2
## small pictures that step without legs of their own, for a row in the fog
@export var distant := false
## goes to the bells it hears, else it only flares
@export var answers := false
## asleep until a ring reaches it, up anyway when the view is right of this x. 0 never sleeps
@export var sleeps_before := 0.0
## mud on a house asleep
@export var cover: Texture2D
## off for what stands too deep in the fog
@export var mirrored := true

@export_storage var woken := false

var houses: Array[HerdHouse] = []

var _land: SlidingLand
# px it has run on it
var _ran := 0.0
var _pace := 0.0
# the ring goes on out there when nobody sees it any more
var _ring := INF
var _bell := Vector2.ZERO
var _reach := 0.0


func _init() -> void:
	add_to_group(BellWave.HEARERS)
	add_to_group(LevelManager.RESETS)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_land = SlidingLand.find(self) if gallops else null
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	for i in builds.size():
		var x := first + length * (i + (rng.randf_range(-0.22, 0.22) if i > 0 else 0.0)) / builds.size()
		var at := Vector2(stands[i] if i < stands.size() else x, row + rng.randf_range(-40.0, 40.0))
		var house := HerdHouse.new(builds[i], water, at, speed, distant)
		house.painter.mirrored = mirrored
		houses.append(house)
		if distant:
			continue
		var steps := rng.randi_range(60, 200)
		_pace = _land.speed if _land != null else 0.0
		_ran = -_pace * steps / 60.0
		house.runs(_ran, _pace)
		house.come_into_view()
		for step in steps:
			_ran += _pace / 60.0
			house.runs(_ran, _pace)
			_walk(house, 1.0 / 60.0)
	super()
	if sleeps_before > 0.0:
		reset()


func reset() -> void:
	_ring = INF
	if sleeps_before <= 0.0:
		return
	var asleep := not woken and view_center(get_viewport()).x < sleeps_before
	for house in houses:
		house.reset(asleep)


# many houses, so it goes on listening
func ring_passes(from: Vector2, was: float, now: float, what: BellWave.Call) -> bool:
	_bell = from
	_reach = what.reach
	if distant:
		_ring = now
	else:
		_hear(was, now)
	return distant


func _hear(was: float, now: float) -> void:
	for house in houses:
		var x := house.pose.at.x + _turn(house.pose.at.x, length) - gone
		if BellWave.passes(_bell, was * hears, now * hears, Vector2(x, house.pose.at.y)):
			house.hear(_bell.x - x, answers and absf(_bell.x - x) < _reach)
			woken = true


func _physics_process(delta: float) -> void:
	if (Engine.get_physics_frames() + dice) % ticks_per_picture > 0:
		return
	delta *= ticks_per_picture
	if distant and _ring < INF:
		_hear(_ring, _ring + BellWave.SPEED * delta)
		_ring += BellWave.SPEED * delta
		if _ring > row + length:
			_ring = INF
	if _land != null:
		_pace = (_land.gone - _ran) / delta
		_ran = _land.gone
	var half := view_rect(get_viewport()).size.x * 0.5 / depth_scale
	var up := _center.x > sleeps_before
	for house in houses:
		var at := house.pose.at.x
		var seen := absf(at + _turn(at, length) - gone - _center.x) < half + house.painter.build.half() + BESIDE
		house.runs(_ran, _pace)
		if seen and not house.is_seen:
			house.come_into_view()
		house.is_seen = seen
		if up and house.heave.sleeps():
			house.heave.wake()
		_walk(house, delta)
	queue_redraw()


func _walk(house: HerdHouse, delta: float) -> void:
	house.walk(speed, delta)


func _draw() -> void:
	if distant:
		_draw_small(false)
		_draw_small(true)
		return
	for house in houses:
		if not house.is_seen:
			continue
		house.painter.paint(self, house.pose, _center + Vector2(gone, 0.0), depth_scale, _turn(house.pose.at.x, length))
		if cover != null and house.heave.kneels() > 0.0:
			house.painter.bury(cover, house.pose, house.heave.kneels())


func _draw_small(lit: bool) -> void:
	for house in houses:
		if house.is_seen:
			house.painter.paint_far(self, house.pose, _center + Vector2(gone, 0.0), depth_scale, _turn(house.pose.at.x, length), lit)
