class_name CrackedBlock
extends StaticBody2D

signal broke

const SIZE := 16.0
const DEBRIS := preload("res://assets/sprites/world/cracked_block_debris.svg")
const SHAKE_RANGE := 260.0

## An Assassin blast within its blast radius of the block centre breaks it
@export var breaks_from_blast: bool = true
@export var breaks_from_dash: bool = true
## his own dash, the one above is that of the enemies
@export var breaks_from_his_dash: bool = false
@export var breaks_from_projectile: bool = true
@export var breaks_from_slam: bool = true

var _broken := false


func _init() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("storable")
	add_to_group("cracked_blocks")
	add_to_group("nav_blockers")


func _enter_tree() -> void:
	Pathfinder.refresh_world(self)


func _exit_tree() -> void:
	Pathfinder.refresh_world(self)


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(SIZE, SIZE)
	shape.shape = rectangle
	add_child(shape)
	MapKit.dress($Sprite2D as Sprite2D, &"cracked_block")


func break_block() -> void:
	if _broken:
		return
	_broken = true
	_spawn_debris()
	_shake_camera()
	broke.emit()
	queue_free()


## he goes on through it in the same tick
func hit_by_dash(_place: Vector2, _way: float) -> bool:
	if not breaks_from_his_dash:
		return false
	collision_layer = 0
	break_block()
	return true


func nav_cells(tile_map: TileMapLayer) -> Array[Vector2i]:
	if _broken:
		var none: Array[Vector2i] = []
		return none
	return Pathfinder.cells_in_rect(tile_map, Rect2(global_position - Vector2(SIZE, SIZE) * 0.5, Vector2(SIZE, SIZE)))


func _spawn_debris() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var burst := CPUParticles2D.new()
	burst.one_shot = true
	burst.emitting = true
	burst.explosiveness = 1.0
	burst.randomness = 0.5
	burst.amount = 14
	burst.lifetime = 0.6
	burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	burst.emission_rect_extents = Vector2(SIZE, SIZE) / 2.0
	burst.direction = Vector2.UP
	burst.spread = 180.0
	burst.gravity = Vector2(0.0, 300.0)
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 120.0
	burst.texture = MapKit.texture_for(self, &"cracked_debris", DEBRIS)
	burst.add_to_group("debris")
	parent.add_child(burst)
	burst.global_position = global_position
	burst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	burst.finished.connect(burst.queue_free)


func _shake_camera() -> void:
	var player := get_tree().get_first_node_in_group("Player") as Node2D
	if player == null or player.global_position.distance_to(global_position) > SHAKE_RANGE:
		return
	var camera := player.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(1.5, 0.12)
