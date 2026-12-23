extends Sprite2D
## claws under a row of spikes with no rock below it, they hold on to what is there

const DEEP := 24.0

@export var shafts: Sprite2D
@export var stumps: Sprite2D

# the rock is there with the second tick
var _ticks := 2


func _physics_process(_delta: float) -> void:
	_ticks -= 1
	if _ticks > 0:
		return
	set_physics_process(false)
	var from := global_position + Vector2.UP
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2.DOWN * DEEP, 1))
	if hit and hit.collider is TileMapLayer:
		return
	region_rect.size.x = shafts.region_rect.size.x
	offset = Vector2(shafts.offset.x, 0.0)
	stumps.texture = null
	show()
