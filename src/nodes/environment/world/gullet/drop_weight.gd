class_name DropWeight
extends Area2D
## a weight the hook pulls down, once: where it strikes, the beast lights up

signal landed

const LAYER := 1
const GRAVITY := 980.0

## px it falls before it strikes
@export_range(16.0, 320.0, 1.0, "suffix:px") var drop := 96.0

var _from := Vector2.ZERO
var _speed := 0.0
var _falling := false
var _heart: Heartbeat

@onready var _picture: Sprite2D = $Picture


func _ready() -> void:
	_from = position
	# it glints through the dark, or nobody would find it
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	_heart = Heartbeat.of(self)
	add_to_group(LevelManager.RESETS)
	_hang()


func hook_attached(hook: GrapplingHook) -> void:
	_hold(false)
	hook.update_rope()
	hook.cleanup_current_hook()
	_falling = true
	set_physics_process(true)


func set_aim(state: HookPoint.Aim, _world_spot := Vector2.ZERO) -> void:
	_picture.frame = 1 if state == HookPoint.Aim.LOCKED else 0


func _physics_process(delta: float) -> void:
	_speed += GRAVITY * delta
	position.y = minf(position.y + _speed * delta, _from.y + drop)
	if position.y < _from.y + drop:
		return
	_falling = false
	set_physics_process(false)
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
	_hold(true)


func _hold(hangs: bool) -> void:
	collision_layer = LAYER if hangs else 0
	if hangs:
		add_to_group(&"Hookable")
	else:
		remove_from_group(&"Hookable")
		_picture.frame = 0
