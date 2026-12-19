class_name LightShaft
extends Node2D

const WORLD_LAYER := 1

@export var max_length := 360.0

@onready var _beam: Sprite2D = $Beam
@onready var _pool: Sprite2D = $Pool
@onready var _dust: CPUParticles2D = $Dust


func _physics_process(_delta: float) -> void:
	set_physics_process(false)
	var along := Vector2(-sin(_beam.skew), cos(_beam.skew))
	var query := PhysicsRayQueryParameters2D.create(position, position + along * max_length, WORLD_LAYER)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var length := max_length
	if not hit.is_empty():
		length = position.distance_to(hit["position"])
	_beam.scale.y = length / _beam.texture.get_height()
	_pool.position = along * length
	_pool.visible = not hit.is_empty()
	_dust.position = along * length * 0.5
	_dust.emission_rect_extents.y = length * 0.4
