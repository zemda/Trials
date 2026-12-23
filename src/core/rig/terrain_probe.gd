class_name TerrainProbe
extends RefCounted

## World, Plank and Moving_platforms, ropes and hook targets are not ground
const DEFAULT_MASK := 1 | 64 | 1024


class Contact:
	var point := Vector2.ZERO
	var normal := Vector2.UP
	var carrier: Node2D = null
	var _local := Vector2.ZERO

	func follow() -> Vector2:
		if carrier != null and is_instance_valid(carrier):
			point = carrier.global_transform * _local
		return point

	func keep(found: Contact) -> void:
		point = found.point
		normal = found.normal
		carrier = found.carrier
		_local = carrier.global_transform.affine_inverse() * point if carrier != null else point


var _space: PhysicsDirectSpaceState2D
var _ray := PhysicsRayQueryParameters2D.new()
var _found := Contact.new()


func _init(world: World2D, mask := DEFAULT_MASK) -> void:
	_space = world.direct_space_state
	_ray.collision_mask = mask
	_ray.hit_from_inside = false


## the contact is reused, good until the next cast, see keep()
func cast(from: Vector2, to: Vector2) -> Contact:
	_ray.from = from
	_ray.to = to
	var hit := _space.intersect_ray(_ray)
	if hit.is_empty():
		return null
	_found.point = hit.position
	_found.normal = hit.normal
	_found.carrier = hit.collider as Node2D
	return _found


func wall_at(from: Vector2, reach: float) -> float:
	_ray.from = from
	_ray.to = from + Vector2(reach, 0.0)
	var hit := _space.intersect_ray(_ray)
	return INF * signf(reach) if hit.is_empty() else (hit.position as Vector2).x
