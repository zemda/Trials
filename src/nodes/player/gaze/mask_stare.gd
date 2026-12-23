class_name MaskStare
extends Node2D
## His face in the light of a mask: the stone begins to climb while he looks back into it, the shield shuts its eyes.
## A golden edge round him says that he is lit.

var _player: Player
var _rig: PlayerRig
var _creep: StoneCreep

@onready var _gaze: PlayerGaze = get_parent()
@onready var _rim: RigSnapshot = $Rim


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -24


func _ready() -> void:
	_player = GameManager.get_player()
	_rim.global_position = Vector2.ZERO
	if GameOptions.rig_enabled():
		_rig = _player.get_node(^"Rig") as PlayerRig
	else:
		_rim.painter = _paint_sprite
	_light(false)


func _physics_process(_delta: float) -> void:
	if _gaze.others.is_empty():
		return
	var met := _gaze.met()
	if met != null:
		if _player.ward.is_up():
			met.turn_back()
		else:
			_stare(met.eyes())
	var lit := _gaze.is_lit(_gaze.eyes()) and not _player.is_dead
	if lit != _rim.visible:
		_light(lit)


func _process(_delta: float) -> void:
	if _rig != null:
		_rim.show_between(_rig.view.last_pose(), _rig.view.current_pose())
	else:
		_rim.set_pose(_rim.pose)


func reset() -> void:
	_light(false)


func _stare(eyes: Vector2) -> void:
	if _creep == null:
		_creep = StoneCreep.of(self)
	_creep.stare(eyes)


func _light(on: bool) -> void:
	_rim.visible = on
	set_process(on)


## the figure of before the rig
func _paint_sprite(canvas: CanvasItem, _pose: RigPose) -> void:
	var sprite := _player.animated_sprite_2d
	var picture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var size := picture.get_size()
	canvas.draw_set_transform_matrix(sprite.get_global_transform_interpolated())
	canvas.draw_texture_rect(picture, Rect2(sprite.offset - size * 0.5, size * Vector2(-1.0 if sprite.flip_h else 1.0, 1.0)), false)
