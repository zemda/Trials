class_name LoomMemory
extends RefCounted
## What he has woven, for the act where the cloths hang.


## the white edges over each strip as runs of px, and him
static func keep(index: int, cloth: LoomCloth, figures: Array[Dictionary]) -> void:
	var sewn: Array[PackedVector2Array] = []
	for edge in cloth.edges.slice(1):
		var runs := PackedVector2Array()
		for run in edge.runs():
			runs.append(Vector2(run) * ClothEdge.CELL)
		sewn.append(runs)
	GameManager.session.keepsakes[_name(index)] = {"edges": sewn, "is_black": cloth.is_black, "figures": figures}


static func has(index: int) -> bool:
	return GameManager.session != null and GameManager.session.keepsakes.has(_name(index))


static func edges_of(index: int) -> Array[PackedVector2Array]:
	var sewn: Array[PackedVector2Array] = []
	if has(index):
		sewn.assign(GameManager.session.keepsakes[_name(index)].edges)
	return sewn


static func figures_of(index: int) -> Array[Dictionary]:
	var figures: Array[Dictionary] = []
	if has(index):
		figures.assign(GameManager.session.keepsakes[_name(index)].figures)
	return figures


static func is_black(index: int) -> bool:
	return has(index) and GameManager.session.keepsakes[_name(index)].is_black


static func _name(index: int) -> String:
	return "cloth %d" % index
