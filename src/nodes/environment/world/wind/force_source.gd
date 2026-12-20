class_name ForceSource
extends Node2D
## pushes the player while it is in the air, the player sums every source in the level

static var _sources: Array[ForceSource] = []


static func any() -> bool:
	return not _sources.is_empty()


## acceleration in px/s2
static func total_at(point: Vector2, frame: int = -1) -> Vector2:
	if frame < 0:
		frame = Engine.get_physics_frames()
	var total := Vector2.ZERO
	for source in _sources:
		total += source.force_at(point, frame)
	return total


func force_at(_point: Vector2, _frame: int) -> Vector2:
	return Vector2.ZERO


func _enter_tree() -> void:
	if not _sources.has(self):
		_sources.append(self)


func _exit_tree() -> void:
	_sources.erase(self)
