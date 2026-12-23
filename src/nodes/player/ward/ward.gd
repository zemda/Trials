class_name PlayerWard
extends Node2D

signal raised
signal turned(projectile: Projectile)

## s the ring stays up
@export_range(0.02, 1.0) var active_for: float = 0.2
## wait after a ward that turned nothing
@export_range(0.0, 3.0) var miss_cooldown: float = 0.5
@export_range(1.0, 3.0) var reflect_speed_scale: float = 1.3
@export_range(0.0, 800.0) var bounce_speed: float = 380.0

var _ticks_left: int = 0
var _cooldown_ticks: int = 0
var _connected: bool = false

@onready var _player: Player = get_parent()
@onready var _ring: Area2D = $Ring
@onready var _shape: CollisionShape2D = $Ring/CollisionShape2D
@onready var _view: WardView = $View


func _ready() -> void:
	_player.player_death.connect(_reset)
	_reset()


func _physics_process(_delta: float) -> void:
	if _player.is_dead or not _player.abilities.has(PlayerAbilities.WARD):
		if is_up() or is_cooling_down():
			_reset()
		return
	_cooldown_ticks = maxi(_cooldown_ticks - 1, 0)
	if _ticks_left > 0:
		_sweep()
		_ticks_left -= 1
		if _ticks_left == 0:
			_lower(true)
	elif _cooldown_ticks == 0 and Input.is_action_just_pressed(AbilityInputs.WARD):
		_raise()


func is_up() -> bool:
	return _ticks_left > 0


func is_cooling_down() -> bool:
	return _cooldown_ticks > 0


## what it met there throws him back
func bounce_off(from: Vector2, speed := bounce_speed) -> void:
	var away := (_player.global_position - from).normalized()
	_player.launch((away + Vector2.UP * 0.4).normalized() * speed)
	_player.abilities.refill_dash()
	_connected = true
	_view.flash()


func _raise() -> void:
	_ticks_left = ceili(active_for * Engine.physics_ticks_per_second)
	_connected = false
	_ring.monitoring = true
	_shape.set_deferred(&"disabled", false)
	_view.show_ring(active_for)
	raised.emit()


func _lower(allow_cooldown: bool) -> void:
	_ring.monitoring = false
	# kept out of the physics space while down, an idle ring nudged player collisions
	_shape.set_deferred(&"disabled", true)
	_view.hide_ring()
	if allow_cooldown and not _connected:
		_cooldown_ticks = ceili(miss_cooldown * Engine.physics_ticks_per_second)


func _reset() -> void:
	_ticks_left = 0
	_cooldown_ticks = 0
	_lower(false)


func _sweep() -> void:
	for body in _ring.get_overlapping_bodies():
		if body is Projectile and not body.reflected:
			_turn(body)
		elif body is Enemy and body.is_harmful() and not _connected:
			bounce_off(body.global_position)
	for area in _ring.get_overlapping_areas():
		var owner_node := area.get_parent()
		if owner_node is MothSwarm and owner_node.is_harmful() and not _connected:
			bounce_off(owner_node.global_position)


func _turn(projectile: Projectile) -> void:
	projectile.reflect_to_shooter(reflect_speed_scale)
	_connected = true
	_view.flash()
	turned.emit(projectile)
