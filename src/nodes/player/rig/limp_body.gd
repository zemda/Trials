extends Node2D
## The figure gone limp: its joints become Verlet points thrown by the killing push, they fall, tumble and fade out.

const Verlet := preload("res://core/rig/verlet_body.gd")
const Probe := preload("res://core/rig/terrain_probe.gd")
const Pose := preload("res://nodes/player/rig/rig_pose.gd")
const Painter := preload("res://nodes/player/rig/rig_painter.gd")
const Body := preload("res://nodes/player/rig/rig_body.gd")

enum { HEAD, TORSO, HAND_NEAR, HAND_FAR, FOOT_NEAR, FOOT_FAR }

const FROM_POSE: Array[int] = [Pose.HEAD, Pose.TORSO, Pose.HAND_NEAR, Pose.HAND_FAR, Pose.FOOT_NEAR, Pose.FOOT_FAR]
const BONES: Array[Vector2i] = [Vector2i(HEAD, TORSO), Vector2i(TORSO, HAND_NEAR), Vector2i(TORSO, HAND_FAR),
		Vector2i(TORSO, FOOT_NEAR), Vector2i(TORSO, FOOT_FAR), Vector2i(FOOT_NEAR, FOOT_FAR), Vector2i(HEAD, HAND_NEAR),
		Vector2i(HEAD, HAND_FAR)]
const SPIN: Array[float] = [1.2, 1.0, 1.3, 1.3, 0.7, 0.7]
const GRAVITY := Vector2(0.0, 900.0)
const SOLID := 0.25

var _bones := Verlet.new()
var _probe: Probe
var _before := PackedVector2Array()
var _pose := Pose.new()
var _age := 0.0
var _life := 1.0


## Fades out over life seconds, then is gone.
func start(pose: Pose, push: Vector2, life: float) -> void:
	_life = life
	_pose.copy_from(pose)
	_pose.blink = true
	_pose.eyes = Vector2.ZERO
	var delta := 1.0 / Engine.physics_ticks_per_second
	for i in FROM_POSE.size():
		_bones.add_point(pose.points[FROM_POSE[i]])
		_bones.push(i, push * SPIN[i], delta)
	for bone in BONES:
		_bones.link(bone.x, bone.y)
	_bones.keep = 0.99
	_bones.iterations = 6
	_bones.friction = 0.3
	_before = _bones.points.duplicate()


func _ready() -> void:
	top_level = true
	z_index = 1
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	global_transform = Transform2D.IDENTITY
	_probe = Probe.new(get_world_2d())


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	_before = _bones.points.duplicate()
	_bones.step(GRAVITY, delta)
	_bones.collide(_probe)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var fraction := Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0
	var at := PackedVector2Array()
	at.resize(_before.size())
	for i in at.size():
		at[i] = _before[i].lerp(_bones.points[i], fraction)
	_fill_pose(at)
	Painter.paint(self, _pose, clampf((_life - _age) / (_life * (1.0 - SOLID)), 0.0, 1.0))


func _fill_pose(at: PackedVector2Array) -> void:
	for i in FROM_POSE.size():
		_pose.points[FROM_POSE[i]] = at[i]
	var mirror := Vector2(_pose.facing, 1.0)
	var torso := at[TORSO]
	_pose.points[Pose.GRID] = torso - (Body.TORSO_CELL + Vector2(0.5, 0.5)) * mirror * Pose.PIXEL
	for i in 2:
		_pose.points[Pose.HIP_NEAR + i] = torso + (Body.HIP_CELLS[i] - Body.TORSO_CELL) * mirror * Pose.PIXEL
		_pose.points[Pose.SHOULDER_NEAR + i] = torso + (Body.SHOULDER_CELLS[i] - Body.TORSO_CELL) * mirror * Pose.PIXEL
