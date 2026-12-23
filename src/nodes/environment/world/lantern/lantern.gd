class_name Lantern
extends Area2D

signal caught_fire
signal went_out

const GROUP := &"light_source"
const KIT_KEY: StringName = &"lantern"
const BODY: Texture2D = preload("res://assets/sprites/world/lantern/lantern.svg")
const FLAME_MAX := Vector2(0.85, 0.8)
const FLAME_MIN := Vector2(0.4, 0.3)
const GLOW_REACH := 1.1
const FLAME_HEIGHT := 14.0
const FLICKER_SPEED := 9.0
const FLICKER_DEPTH := 0.06
## pixels the halo round a lit flame reaches, it shows against the unlit backdrop
const HALO_RADIUS := 60.0
const HALO_ALPHA := 0.55

## seconds a touch or a hook hit keeps it burning
@export_range(0.5, 30.0) var burn_time: float = 4.0
## pixels from the flame inside which lumen blocks are solid
@export_range(16.0, 400.0) var radius: float = 96.0
## seconds before it goes out during which its blocks blink
@export_range(0.0, 3.0) var warn_time: float = 0.8
@export var light_color: Color = Color(1.0, 0.72, 0.38)

var _left := 0
var _total := 1
var _clock := 0.0
var _flame_scale := Vector2.ONE
var _energy := 1.0
var _player: Player

@onready var _body: Sprite2D = $Body
@onready var _flame: Sprite2D = $Flame
@onready var _light: PointLight2D = $Light
@onready var _halo: Sprite2D = $Halo


func _init() -> void:
	collision_layer = 1 << 11
	collision_mask = 2
	add_to_group(GROUP)
	set_physics_process(false)
	set_process(false)


func _ready() -> void:
	_total = maxi(1, roundi(burn_time * Engine.physics_ticks_per_second))
	_body.texture = MapKit.texture_for(self, KIT_KEY, BODY)
	_light.color = light_color
	_light.texture = LightDisc.texture()
	_light.texture_scale = LightDisc.scale_for(radius * GLOW_REACH)
	_halo.texture = LightDisc.texture()
	_halo.scale = Vector2.ONE * LightDisc.scale_for(HALO_RADIUS)
	_player = GameManager.get_player()
	add_to_group(LevelManager.RESETS)
	body_entered.connect(_on_body_entered)
	PlayerGlow.ensure(_player)
	_paint()


func _physics_process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		extinguish()
		went_out.emit()
		return
	_paint()


func _process(delta: float) -> void:
	_clock += delta
	_flicker()


func light() -> void:
	var was_lit := is_lit()
	_left = _total
	set_physics_process(true)
	set_process(true)
	_paint()
	if not was_lit:
		caught_fire.emit()


func extinguish() -> void:
	_left = 0
	set_physics_process(false)
	set_process(false)
	_paint()


func reset() -> void:
	extinguish()


func hit_by_hook() -> void:
	light()


func is_lit() -> bool:
	return _left > 0


func is_dying() -> bool:
	return is_lit() and _left <= roundi(warn_time * Engine.physics_ticks_per_second)


func light_position() -> Vector2:
	return global_position + Vector2(0.0, -FLAME_HEIGHT)


func _on_body_entered(body: Node2D) -> void:
	if body == _player and _touches_player():
		light()


## the enter signal can arrive after a respawn teleport, the space knows where the player is now
func _touches_player() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = $Touch.shape
	query.transform = $Touch.global_transform
	query.collision_mask = collision_mask
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _paint() -> void:
	var fraction := float(_left) / _total
	_flame.visible = is_lit()
	_light.visible = is_lit()
	_halo.visible = is_lit()
	_flame_scale = FLAME_MIN.lerp(FLAME_MAX, fraction)
	_energy = lerpf(0.45, 1.0, fraction)
	_flicker()


func _flicker() -> void:
	var wobble := 1.0 + sin(_clock * FLICKER_SPEED) * FLICKER_DEPTH
	_flame.scale = _flame_scale * Vector2(1.0, wobble)
	_light.energy = _energy * (2.0 - wobble)
	_halo.modulate = Color(light_color, HALO_ALPHA * _light.energy)
