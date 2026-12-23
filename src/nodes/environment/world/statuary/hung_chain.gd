extends Sprite2D
## chain of a hung mask, up to the rock over it or as long as it was hung

const LINKS := 16.0
const REACH := 96.0

@export var plate: Sprite2D

# the rock is there with the second tick
var _ticks := 2


func _ready() -> void:
	_hang(region_rect.size.y)


func _physics_process(_delta: float) -> void:
	_ticks -= 1
	if _ticks > 0:
		return
	set_physics_process(false)
	var top := global_position + Vector2.UP * (region_rect.size.y + REACH)
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, top, 1))
	if hit:
		_hang(roundf(global_position.y - (hit.position as Vector2).y))


func _hang(length: float) -> void:
	region_rect = Rect2(0.0, ceilf(length / LINKS) * LINKS - length, region_rect.size.x, length)
	offset.y = -length
	plate.position.y = -length
