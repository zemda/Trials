class_name TerrainProbe
extends RefCounted
## Ray and point queries against what feet and hands can touch, and contacts that ride along with moving colliders.

## World, Plank and Moving_platforms; ropes and hook targets are not ground.
const DEFAULT_MASK := 1 | 64 | 1024


class Contact:
	var point := Vector2.ZERO
	var normal := Vector2.UP
	var collider: Node2D = null
	var local := Vector2.ZERO

	func follow() -> Vector2:
		if collider != null and is_instance_valid(collider):
			point = collider.global_transform * local
		return point


var rays_cast := 0

var _space: PhysicsDirectSpaceState2D
var _ray := PhysicsRayQueryParameters2D.new()
var _point := PhysicsPointQueryParameters2D.new()


func _init(world: World2D, mask := DEFAULT_MASK) -> void:
	_space = world.direct_space_state
	_ray.collision_mask = mask
	_ray.hit_from_inside = false
	_point.collision_mask = mask


func cast(from: Vector2, to: Vector2) -> Contact:
	rays_cast += 1
	_ray.from = from
	_ray.to = to
	var hit := _space.intersect_ray(_ray)
	if hit.is_empty():
		return null
	var contact := Contact.new()
	contact.point = hit.position
	contact.normal = hit.normal
	contact.collider = hit.collider as Node2D
	if contact.collider != null:
		contact.local = contact.collider.global_transform.affine_inverse() * contact.point
	return contact


func is_solid(point: Vector2) -> bool:
	_point.position = point
	return not _space.intersect_point(_point, 1).is_empty()
