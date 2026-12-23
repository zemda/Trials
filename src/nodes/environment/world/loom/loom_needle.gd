class_name LoomNeedle
extends Node2D
## Hangs from the beam on its thread over the place where he sews, swings after him and stabs there as he does.

const TILT := 0.5
const STAB := 0.07

## px it waits over the edge
@export var lift := 16.0
## px from its eye down to where it is in the yarn
@export var reach := 28.0
## where its thread goes behind the beam
@export var beam := -414.0
## radians for each px/s
@export var leans := 0.0012
## px over its eye until the thread is straight
@export var bow := 34.0

var _side := RigSpring.new(3.2, 0.6)
var _height := RigSpring.new(2.4, 0.75)
var _tilt := RigSpring.new(2.2, 0.25)
var _dip := 0.0
## the edge it stabs or has left
var _seam := 0.0
## where he was and is, seen from the cloth
var _was := 0.0
var _now := 0.0
var _player: Player
var _cloth: LoomCloth

@onready var _blade: Sprite2D = $Blade
@onready var _thread: Line2D = $Thread


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_player = GameManager.get_player()
	_cloth = owner
	# after him
	process_physics_priority = 5
	reset()


func reset() -> void:
	visible = false
	_dip = 0.0


func _physics_process(_delta: float) -> void:
	_was = _now
	_now = _place()


func _process(delta: float) -> void:
	var level := _cloth.his_level()
	var is_used := _cloth.sewn_from > 0 and not _cloth.sinks and level >= 0 and level < _cloth.ways.size()
	if not visible:
		if not is_used:
			return
		_now = _place()
		_was = _now
		_side.snap(_now)
		_height.snap(beam)
		_tilt.snap(0.0)
		visible = true
	var over := lerpf(_was, _now, Engine.get_physics_interpolation_fraction()) if get_tree().physics_interpolation else _now
	var edge := -(level + 1) * _cloth.strip * _cloth.cell
	var stabs := is_used and _cloth.sews
	if stabs:
		_seam = edge
	_dip = move_toward(_dip, float(stabs), delta / STAB)
	_side.step(over, delta)
	_height.step(edge - lift if is_used else beam, delta)
	_tilt.step(clampf(_side.velocity * leans, -TILT, TILT), delta)
	visible = is_used or _height.value > beam + 1.0
	_hang(Vector2(_side.value, _height.value).lerp(Vector2(over, _seam), _dip) - Vector2(0.0, reach), _tilt.value * (1.0 - _dip), over)


func _place() -> float:
	return _cloth.needle_over(_cloth.to_local(_player.global_position).x - _cloth.corner().x)


func _hang(eye: Vector2, tilt: float, over: float) -> void:
	_blade.position = eye
	_blade.rotation = tilt
	var top := Vector2(over, minf(beam, eye.y))
	var bend := eye + Vector2(0.0, -minf(bow, (eye.y - top.y) * 0.5)).rotated(tilt)
	var last := _thread.get_point_count() - 1
	for i in last + 1:
		var share := i / float(last)
		_thread.set_point_position(i, eye.lerp(bend, share).lerp(bend.lerp(top, share), share))
