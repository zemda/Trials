class_name ShadeView
extends Node2D
## the pale copy of the player, drawn with the same rig

const TINTED_RIG := preload("res://nodes/player/rig/tinted_rig.tscn")
const TINT := Color(0.8, 0.87, 1.0, 0.6)

var _group: TintedRig
var _rig: PlayerRig
var _sprite: Sprite2D
var _last_pos := Vector2.ZERO
var _last_vel := Vector2.ZERO
var _shown := false


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	if GameOptions.rig_enabled():
		_group = TINTED_RIG.instantiate()
		_group.tint = TINT
		_group.visible = false
		add_child(_group)
		_rig = _group.rig
	else:
		_sprite = Sprite2D.new()
		_sprite.self_modulate = TINT
		_sprite.visible = false
		add_child(_sprite)


func group() -> Node2D:
	return _group


func show_pose(pos: Vector2, flip: bool, packed: int, source: AnimatedSprite2D) -> void:
	var fresh := not _shown
	_shown = true
	if _rig == null:
		_sprite.texture = source.sprite_frames.get_frame_texture(source.animation, source.frame)
		_sprite.flip_h = flip
		_sprite.position = pos + Vector2(0.0, -16.0)
		_sprite.visible = true
		return
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	if fresh:
		_rig.reset_pose(pos, -1.0 if flip else 1.0)
	RigStateCodec.apply(_rig.input, packed, pos, flip, dt, fresh, _last_pos, _last_vel)
	_last_pos = pos
	_last_vel = _rig.input.velocity
	_rig.step(dt)
	_group.visible = true


func mirror(flip: Transform2D) -> void:
	transform = flip
	# the rig group is top level, it takes the flip itself
	if _group != null:
		_group.transform = flip


func hide_pose() -> void:
	_shown = false
	if _rig != null:
		_group.visible = false
	else:
		_sprite.visible = false
