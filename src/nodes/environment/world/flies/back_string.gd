class_name BackString
extends TiedString

const SHOULDER := Vector2(7.6, 2.0) * RigPose.CELL
const SPRITE_BACK := Vector2(0.0, -12.0)
const LAGS := 0.32
const FOLLOWS := 5.0
const TORN := 1500.0

var _player: Player
var _rig: PlayerRig
var _torn := 0.0
var _is_behind := false

@onready var _front := z_index


func _ready() -> void:
	super()
	process_physics_priority = PlayerRig.AFTER_PLAYER + 1
	_player = GameManager.get_player()
	_rig = _player.get_node(^"Rig") as PlayerRig


func _process(delta: float) -> void:
	super(delta)
	visible = _player.visible


func _physics_process(delta: float) -> void:
	lean = lerpf(lean, 0.0 if not is_nan(held_at) else _player.velocity.x * LAGS, 1.0 - exp(-FOLLOWS * delta))
	var back := _player.global_position + SPRITE_BACK
	var turned := -1.0 if _player.animated_sprite_2d.flip_h else 1.0
	if _rig.is_physics_processing():
		var pose := _rig.view.current_pose() as RigPose
		back = pose.points[RigPose.CHEST] + Vector2(0.0, SHOULDER.y)
		turned = clampf(pose.yaw * 2.0, -1.0, 1.0)
		if not is_nan(held_at):
			hold_by(pose)
	_torn = _torn + TORN * delta if _player.is_dead else 0.0
	step(back - Vector2(SHOULDER.x * turned, _torn), delta)
	_is_behind = is_nan(held_at) and bends_at() != Vector2.INF and (_is_behind or is_used())
	z_index = 0 if _is_behind else _front
