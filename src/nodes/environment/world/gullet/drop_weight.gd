class_name DropWeight
extends Area2D
## a weight that comes down once, by the hook or by itself: where it strikes, the beast lights up

signal landed

const LAYER := 1
const GRAVITY := 980.0
## its ring, px over it
const RING := 32.0

## px it falls before it strikes
@export_range(16.0, 320.0, 1.0, "suffix:px") var drop := 96.0
## where it lies once it has struck: in front of all, or in what it struck
@export var rest_z := RenderingServer.CANVAS_ITEM_Z_MAX
@export_range(-45.0, 45.0, 1.0, "radians_as_degrees") var rest_lean := 0.0
## px of chain from its ring up while it hangs, 0 for none
@export_range(0.0, 320.0, 1.0, "suffix:px") var chain := 0.0

var _from := Vector2.ZERO
var _speed := 0.0
var _falling := false
var _heart: Heartbeat

@onready var _picture: Sprite2D = $Picture
@onready var _chain: Sprite2D = $Chain


func _ready() -> void:
	_from = position
	_heart = Heartbeat.of(self)
	add_to_group(LevelManager.RESETS)
	_hang()


func hook_attached(hook: GrapplingHook) -> void:
	fall()
	hook.update_rope()
	hook.cleanup_current_hook()


func fall() -> void:
	if not is_in_group(GrapplingHook.HOOKABLE):
		return
	_hold(false)
	_falling = true
	set_physics_process(true)


func set_aim(state: HookPoint.Aim, _world_spot := Vector2.ZERO) -> void:
	_picture.frame = 1 if state == HookPoint.Aim.LOCKED else 0


func _physics_process(delta: float) -> void:
	_speed += GRAVITY * delta
	position.y = minf(position.y + _speed * delta, _from.y + drop)
	_pay_out()
	if position.y < _from.y + drop:
		return
	_falling = false
	set_physics_process(false)
	z_index = rest_z
	_picture.rotation = rest_lean
	_heart.hurt.emit(global_position)
	landed.emit()


func reset() -> void:
	position = _from
	reset_physics_interpolation()
	_hang()


func _hang() -> void:
	_speed = 0.0
	_falling = false
	set_physics_process(false)
	# it glints through the dark, or nobody would find it
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	_picture.rotation = 0.0
	_pay_out()
	_hold(true)


func _pay_out() -> void:
	_chain.visible = chain > 0.0
	var length := chain + position.y - _from.y
	_chain.region_rect.size.y = length
	_chain.position.y = -RING - length


func _hold(hangs: bool) -> void:
	collision_layer = LAYER if hangs else 0
	if hangs:
		add_to_group(GrapplingHook.HOOKABLE)
	else:
		remove_from_group(GrapplingHook.HOOKABLE)
		_picture.frame = 0
