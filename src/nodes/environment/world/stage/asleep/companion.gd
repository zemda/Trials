class_name Companion
extends Node2D

signal got_up
signal became_one

const SIT := &"SIT"
const RISE := &"RISE"
const TINT := Color(0.62, 0.57, 1.0, 0.6)
## s from the boards to its feet, and from its own steps into his
const RISES := 0.95
const FALLS_IN := 0.5
## px/s²
const PICKS_UP := 420.0
const FADES := 1.1
const HEAD := Vector2(0.0, -24.0)

## sits here until he comes, else it is with him from the start
@export var waits := true
## px to him at which it looks up and at which it gets up
@export var looks_up := 176.0
@export var gets_up := 124.0
## px it keeps to him, and how much of his way it takes to get there
@export var beside := 27.0
@export_range(0.0, 1.0) var closes_in := 0.12
## x between which it comes nearer until the two are one, none keeps it beside him
@export var joins := Vector2.ZERO

var _player: Player
var _his: PlayerRig
var _line: GhostHook
var _pose := RigPose.new()
var _at := Vector2.ZERO
var _speed := 0.0
var _aside := 0.0
var _farthest := -INF
## s since it got up and since they are one, below 0 not yet
var _up := -1.0
var _one := -1.0

@onready var _own: PlayerRig = $Own
@onready var _figure: TintedRig = $Figure
@onready var _view: RigView = _figure.rig.view
@onready var _glow: Sprite2D = $Glow


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	process_physics_priority = PlayerRig.AFTER_PLAYER + 1
	_player = GameManager.get_player()
	_his = _player.get_node("Rig")
	_line = GhostHook.new((_player.hook as GrapplingHook).wrap_mask)
	_view.add_child(_line)
	_view.move_child(_line, 0)
	reset()


func reset() -> void:
	_at = global_position
	_speed = 0.0
	_aside = beside
	_farthest = -INF
	_up = -1.0 if waits else RISES + FALLS_IN
	_one = -1.0
	_own.reset_pose(_at, -1.0)
	_view.restart()
	_line.clear()
	_figure.tint = TINT
	_figure.visible = true
	_glow.visible = false
	set_physics_process(true)


func _process(_delta: float) -> void:
	_line.show_between(Engine.get_physics_interpolation_fraction())


func _physics_process(delta: float) -> void:
	var his_rig_runs := _his.is_physics_processing()
	if _up < RISES + FALLS_IN:
		_move_itself(delta)
	elif not his_rig_runs:
		_step_like_him(delta)
	_keep_beside(delta)
	_pose.copy_from(_own.view.current_pose())
	if _up >= RISES:
		if his_rig_runs:
			_fall_in_with(_his.view.current_pose())
		_throw_with_him(delta)
	_pose = _view.capture(_pose)
	if _one >= 0.0:
		_melt(delta)


func _move_itself(delta: float) -> void:
	var to_him := _player.global_position.x - _at.x
	if _up >= 0.0:
		_up += delta
	elif absf(to_him) < gets_up:
		_up = 0.0
		got_up.emit()
	var before := _speed
	if _up > RISES:
		_speed = move_toward(_speed, _player.velocity.x, PICKS_UP * delta)
		_at.x += _speed * delta
	var input := _own.input
	input.tick += 1
	input.position = _at
	input.velocity.x = _speed
	input.acceleration.x = (_speed - before) / delta
	input.steer = signf(_speed if _speed != 0.0 else to_him)
	input.ability = SIT if _up < 0.0 else RISE if _up < RISES else &""
	input.aim = _player.global_position + HEAD if absf(to_him) < looks_up else Vector2.INF
	_own.step(delta)
	_aside = _at.x - _player.global_position.x


func _fall_in_with(his: RigPose) -> void:
	_view.world_grid = _his.view.world_grid
	var own := _own.view.current_pose() as RigPose
	_pose.copy_from(his)
	_pose.carry(Vector2(_aside, 0.0))
	if _up < RISES + FALLS_IN:
		_pose.blend(own, _pose, smoothstep(RISES, RISES + FALLS_IN, _up))


## the classic player has no rig running, then its own one is stepped from what he does
func _step_like_him(delta: float) -> void:
	var at := _player.global_position + Vector2(_aside, 0.0)
	var flip := _player.animated_sprite_2d.flip_h
	var figure := FigureState.of(_player)
	var jumped := at.distance_to(_at) > PlayerRig.TELEPORT
	if jumped:
		_own.reset_pose(at, -1.0 if flip else 1.0)
	RigStateCodec.apply(_own.input, figure, at, flip, delta, jumped, _at, _own.input.velocity)
	FigureState.apply(_own.input, figure, at)
	_own.step(delta)
	_at = at


func _throw_with_him(delta: float) -> void:
	var by := Vector2(_aside, 0.0)
	var hook := _player.hook as GrapplingHook
	var hand := hook.global_position + by
	var anchor := hook.get_anchor()
	var state := RigStateCodec.hook_of(RigStateCodec.pack_player(_player))
	_line.step(state, hand, anchor.global_position + by if anchor != null else hand, delta)


func _keep_beside(delta: float) -> void:
	var keeps := beside
	if joins != Vector2.ZERO:
		_farthest = maxf(_farthest, _player.global_position.x)
		keeps *= 1.0 - smoothstep(joins.x, joins.y, _farthest)
		if _farthest >= joins.y and _one < 0.0:
			_one = 0.0
			_glow.visible = true
			became_one.emit()
	var side := -1.0 if _aside < 0.0 else 1.0
	_aside = move_toward(_aside, keeps * side, absf(_player.velocity.x) * delta * closes_in)


func _melt(delta: float) -> void:
	_one = minf(_one + delta / FADES, 1.0)
	_figure.tint.a = TINT.a * (1.0 - _one)
	_glow.global_position = _player.global_position + HEAD * 0.5
	_glow.modulate.a = sin(PI * _one)
	if _one == 1.0:
		_figure.visible = false
		_glow.visible = false
		_line.clear()
		set_physics_process(false)
