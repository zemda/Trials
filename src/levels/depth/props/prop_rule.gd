@abstract
class_name PropRule
extends Resource

@export var scene: PackedScene
## Share of matching spots that get a prop, picked by a hash of the cell so it never changes between runs.
@export_range(0.0, 1.0) var chance := 1.0
@export var salt := 0
@export var caves := true
@export var outdoors := true


@abstract func place(context: DepthContext, into: PropLayer) -> void


func picked(cell: Vector2i) -> bool:
	return _hash(cell) < chance


func allowed(context: DepthContext, world: Vector2) -> bool:
	return caves if context.is_walled(world) else outdoors


func _hash(cell: Vector2i) -> float:
	var h := hash(Vector3i(cell.x, cell.y, salt))
	return float(h % 10007) / 10007.0
