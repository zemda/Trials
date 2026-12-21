class_name NullShroud
extends Area2D

const KIT_KEY: StringName = &"veil"
const TILE := 16.0
const VEIL: Texture2D = preload("res://assets/sprites/world/shade/veil.svg")
const DRIFT_SPEED := 6.0
const EDGE := Color(0.72, 0.76, 0.82, 0.35)

## size in tiles
@export var size: Vector2i = Vector2i(6, 4)

var _player: Player
var _veil: Sprite2D
var _drift := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var extent := Vector2(size) * TILE
	var shape := RectangleShape2D.new()
	shape.size = extent
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	_veil = Sprite2D.new()
	_veil.texture = MapKit.texture_for(self, KIT_KEY, VEIL)
	_veil.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_veil.region_enabled = true
	_veil.region_rect = Rect2(Vector2.ZERO, extent)
	_veil.z_index = 2
	add_child(_veil)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	_release()


func _process(delta: float) -> void:
	_drift = fposmod(_drift + DRIFT_SPEED * delta, TILE)
	_veil.region_rect.position.y = -_drift


func is_suppressing() -> bool:
	return _player != null


func _draw() -> void:
	var half := Vector2(size) * TILE / 2.0
	draw_rect(Rect2(-half, half * 2.0), EDGE, false, 1.0)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player != null and _player == null:
		_player = player
		_player.abilities.suppress(true)


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_release()


func _release() -> void:
	if _player != null and is_instance_valid(_player):
		_player.abilities.suppress(false)
	_player = null
