class_name WormLine
extends RoutePath
## a laid line, and where on it a worm's back is out of the rock

const STEP := 4.0

## from and to along the line, each on one straight leg
var bare := PackedVector2Array()


func _init(route: PackedVector2Array, ground: TileMapLayer, onto_ground: Transform2D) -> void:
	super(route, false)
	var start := 0.0
	for i in corners.size() - 1:
		_find_bare(corners[i], corners[i + 1], start, ground, onto_ground)
		start = _lengths[i]


## the straight leg both distances are on, -1 if there is a corner between them
func leg_of(from: float, to: float) -> int:
	var start := 0.0
	for i in _lengths.size():
		if to <= _lengths[i]:
			return i if from >= start else -1
		start = _lengths[i]
	return -1


func _find_bare(from: Vector2, to: Vector2, start: float, ground: TileMapLayer, onto_ground: Transform2D) -> void:
	var long := from.distance_to(to)
	var under_back := Vector2.UP * (Worm.HEIGHT - 1.0)
	var out_since := -1.0
	var at := 0.0
	while at < long:
		var next := minf(at + STEP, long)
		var back := from.lerp(to, (at + next) * 0.5 / long) + under_back
		if ground.get_cell_source_id(ground.local_to_map(onto_ground * back)) == -1:
			if out_since < 0.0:
				out_since = at
		elif out_since >= 0.0:
			bare.append(Vector2(start + out_since, start + at))
			out_since = -1.0
		at = next
	if out_since >= 0.0:
		bare.append(Vector2(start + out_since, start + long))
