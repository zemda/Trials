@abstract
class_name PropRule
extends Resource

@export var scene: PackedScene
## Share of matching spots that get a prop, picked by a hash of the cell so it never changes between runs.
@export_range(0.0, 1.0) var chance := 1.0
@export var salt := 0
@export var caves := true
@export var outdoors := true
## px around the spot that must be free of hazards, hooks and checkpoints, 0 for any spot.
@export var keep_clear := 0.0


@abstract func place(context: DepthContext, into: PropLayer) -> void


func picked(cell: Vector2i) -> bool:
	return _hash(cell) < chance


func allowed(context: DepthContext, world: Vector2) -> bool:
	if not (caves if context.is_walled(world) else outdoors):
		return false
	return keep_clear <= 0.0 or not context.watch.covers(Rect2(world, Vector2.ZERO).grow(keep_clear))


func _hash(cell: Vector2i) -> float:
	var h := hash(Vector3i(cell.x, cell.y, salt))
	return float(h % 10007) / 10007.0
