class_name LimpBody
extends LimpFigure
## The dead one: thrown by the killing push it falls, tumbles and fades out.


const SPIN: Array[float] = [1.2, 1.1, 1.0, 1.3, 1.3, 0.7, 0.7]
## how high over the floor head, chest, hips and hands come to rest
const LYING: Array[float] = [8.0 * RigPose.CELL, 9.0 * RigPose.CELL, 4.0 * RigPose.CELL, ArmPair.FIST, ArmPair.FIST]
## he tips over the way he was pushed, or forward if that was hardly sideways (px/s)
const TOPPLE := 25.0
const SIDEWAYS := 40.0
const SOLID := 0.25

var _figure := RigSnapshot.new()
var _probe: TerrainProbe
var _age := 0.0
var _life := 1.0


## Fades out over life seconds, then is gone.
func start(pose: RigPose, push: Vector2, life: float) -> void:
	_life = life
	_go_limp(pose)
	var delta := 1.0 / Engine.physics_ticks_per_second
	for i in COUNT:
		_bones.push(i, push * SPIN[i], delta)
	_bones.push(HEAD, Vector2(TOPPLE * signf(push.x if absf(push.x) > SIDEWAYS else pose.yaw), 0.0), delta)
	_bones.keep = 0.99
	_bones.iterations = 6
	_bones.friction = 0.3


func _ready() -> void:
	_figure.z_index = RigView.Z
	add_child(_figure)
	_probe = TerrainProbe.new(get_world_2d())


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	_remember()
	_bones.step(GRAVITY, delta)
	_bones.collide(_probe)
	for i in LYING.size():
		_bones.hold_up(i, LYING[i], _probe)
	_keep_head_out()


func _keep_head_out() -> void:
	for side in 2:
		var reach := RigSpine.HALF_HEAD if side == 1 else -RigSpine.HALF_HEAD
		var wall := _probe.wall_at(_bones.points[HEAD], reach)
		if is_finite(wall):
			_bones.points[HEAD].x = wall - reach


func _process(_delta: float) -> void:
	_follow_bones()
	_figure.set_pose(_pose)
	_figure.self_modulate.a = clampf((_life - _age) / (_life * (1.0 - SOLID)), 0.0, 1.0)
