class_name HerdRow
extends WaterPlane

const BESIDE := 90.0

## px after which the row comes again
@export var length := 2600.0
@export var builds: Array[HouseBuild] = []
@export var first := 0.0
@export var speed := 42.0
@export var dice := 1
@export_range(1, 6) var ticks_per_picture := 2

var _poses: Array[HousePose] = []
var _gaits: Array[HouseGait] = []
var _painters: Array[HousePainter] = []
var _awake: Array[bool] = []


func _init() -> void:
	add_to_group(BellWave.HEARERS)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	for i in builds.size():
		var painter := HousePainter.new()
		painter.build = builds[i]
		painter.water = water
		var pose := HousePose.new()
		pose.at = Vector2(first + length * (i + (rng.randf_range(-0.22, 0.22) if i > 0 else 0.0)) / builds.size(), row + rng.randf_range(-40.0, 40.0))
		var gait := HouseGait.new(builds[i].hips, builds[i].depth)
		gait.plant(pose.at)
		_poses.append(pose)
		_gaits.append(gait)
		_painters.append(painter)
		_awake.append(true)
		for step in rng.randi_range(60, 200):
			_walk(i, 1.0 / 60.0)
	super()


# many houses, so it goes on listening
func ring_passes(from: Vector2, was: float, now: float, _what: BellWave.Call) -> bool:
	for pose in _poses:
		if BellWave.passes(from, was, now, Vector2(pose.at.x + _turn(pose.at.x, length) - gone, pose.at.y)):
			pose.flare = 1.0
	return false


func _physics_process(delta: float) -> void:
	var half := view_rect(get_viewport()).size.x * 0.5 / depth_scale
	for i in _poses.size():
		var pose := _poses[i]
		var seen := absf(pose.at.x + _turn(pose.at.x, length) - gone - _center.x) < half + _painters[i].build.half() + BESIDE
		if seen:
			if not _awake[i]:
				_gaits[i].plant(pose.at)
			_walk(i, delta)
		else:
			pose.at.x += speed * delta
		_awake[i] = seen
	if Engine.get_physics_frames() % ticks_per_picture == 0:
		queue_redraw()


func _walk(i: int, delta: float) -> void:
	var pose := _poses[i]
	pose.at.x += speed * delta
	_gaits[i].step(pose.at, Vector2(speed, 0.0), delta)
	pose.sink = lerpf(pose.sink, 3.0 * _gaits[i].in_the_air(), 1.0 - exp(-6.0 * delta))
	pose.flare *= exp(-WalkingHouse.CALM * delta)
	pose.take_feet(_gaits[i])


func _draw() -> void:
	for i in _poses.size():
		if _awake[i]:
			_painters[i].paint(self, _poses[i], _center + Vector2(gone, 0.0), depth_scale, _turn(_poses[i].at.x, length))
