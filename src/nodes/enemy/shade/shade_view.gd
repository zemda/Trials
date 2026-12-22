class_name ShadeView
extends Node2D
## the player's own figure turned against them, as a mirror would show it

const TINTED_RIG := preload("res://nodes/player/rig/tinted_rig.tscn")
## so far outside of the view it is still drawn (px)
const MARGIN := 64.0

var _group: TintedRig
var _player: Player
var _source: PlayerRig
var _pose := RigPose.new()
var _last_pos := Vector2.ZERO
var _last_vel := Vector2.ZERO
var _shown := false


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	# after the rig it copies
	process_physics_priority = PlayerRig.AFTER_PLAYER + 1
	_group = TINTED_RIG.instantiate()
	_group.material = DoubleLook.material_for(self)
	_group.visible = false
	add_child(_group)


func group() -> Node2D:
	return _group


func follow(player: Player) -> void:
	_player = player
	_source = player.get_node_or_null("Rig") as PlayerRig


func mirror(flip: Transform2D) -> void:
	transform = flip
	# the rig group is top level, it takes the flip itself
	_group.transform = flip


func hide_pose() -> void:
	_player = null
	_shown = false
	_group.visible = false


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	var seen := DepthPlane.view_rect(get_viewport()).grow(MARGIN).has_point(_group.transform * _player.global_position)
	if not seen:
		_shown = false
		_group.visible = false
		return
	# the classic player has no rig running, then this one is stepped from what the echo is stepped from
	if _source != null and _source.is_physics_processing():
		_copy_pose()
	else:
		_step_rig(delta)
	_shown = true
	_group.visible = true


func _copy_pose() -> void:
	var view := _group.rig.view
	var from := _source.view.current_pose() as RigPose
	if not _shown or from.points[RigPose.ROOT].distance_to(_pose.points[RigPose.ROOT]) > PlayerRig.TELEPORT:
		view.restart()
	view.world_grid = _source.view.world_grid
	_pose.copy_from(from)
	_pose = view.capture(_pose)


func _step_rig(delta: float) -> void:
	var rig := _group.rig
	var pos := _player.global_position
	var flip := _player.animated_sprite_2d.flip_h
	var figure := FigureState.of(_player)
	if not _shown:
		rig.reset_pose(pos, -1.0 if flip else 1.0)
	RigStateCodec.apply(rig.input, figure, pos, flip, delta, not _shown, _last_pos, _last_vel)
	FigureState.apply(rig.input, figure, pos)
	_last_pos = pos
	_last_vel = rig.input.velocity
	rig.step(delta)
