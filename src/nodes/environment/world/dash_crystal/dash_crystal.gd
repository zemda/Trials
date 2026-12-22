class_name DashCrystal
extends Area2D

const FULL: Texture2D = preload("res://assets/sprites/world/abilities/dash_crystal.svg")
const EMPTY: Texture2D = preload("res://assets/sprites/world/abilities/dash_crystal_empty.svg")
const DOT: Texture2D = preload("res://dot.png")
const BOB_HEIGHT := 1.5
const BOB_SPEED := 3.0

## seconds until it grows back
@export var respawn_time: float = 2.5

var _regrow_left := 0.0
var _clock := 0.0
var _player: Player

@onready var _sprite: Sprite2D = $Sprite2D


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false


func _ready() -> void:
	_player = GameManager.get_player()
	_player.player_death.connect(restore)


func _process(delta: float) -> void:
	_clock += delta
	_sprite.position.y = sin(_clock * BOB_SPEED) * BOB_HEIGHT if is_ready() else 0.0


func _physics_process(delta: float) -> void:
	if not is_ready():
		_regrow_left = maxf(_regrow_left - delta, 0.0)
		if is_ready():
			_sprite.texture = FULL
		return
	var abilities := _player.abilities
	if abilities.has(PlayerAbilities.DASH) and not abilities.is_dash_charged() and overlaps_body(_player):
		abilities.refill_dash()
		_player.jump.forget_wall()
		_regrow_left = respawn_time
		_sprite.texture = EMPTY
		_shatter()


func is_ready() -> bool:
	return _regrow_left <= 0.0


func restore() -> void:
	_regrow_left = 0.0
	_sprite.texture = FULL


func _shatter() -> void:
	var burst := CPUParticles2D.new()
	burst.texture = DOT
	burst.one_shot = true
	burst.emitting = true
	burst.explosiveness = 1.0
	burst.amount = 10
	burst.lifetime = 0.4
	burst.spread = 180.0
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 100.0
	burst.gravity = Vector2(0.0, 200.0)
	burst.color = Color(0.45, 0.9, 1.0)
	burst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(burst)
	burst.finished.connect(burst.queue_free)
