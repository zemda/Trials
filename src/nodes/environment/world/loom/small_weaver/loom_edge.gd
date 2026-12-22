class_name LoomEdge
extends StaticBody2D
## A woven edge he runs on, its left end here. It has holes and can be unpicked tile by tile.

const TILE := 16.0

## in tiles
@export var tiles := 40
## first tile and number of tiles that were never woven
@export var holes: Array[Vector2i] = []
@export var colour := Color(0.74, 0.72, 0.78)

var _shapes: Array[CollisionShape2D] = []
var _cloth: Array[Polygon2D] = []


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE, 6.0)
	for i in tiles:
		var shape := CollisionShape2D.new()
		shape.shape = box
		shape.one_way_collision = true
		shape.position = Vector2((i + 0.5) * TILE, 3.0)
		add_child(shape)
		_shapes.append(shape)
		var piece := Polygon2D.new()
		piece.polygon = [Vector2(0, 0), Vector2(TILE - 1.0, 0), Vector2(TILE - 1.0, 6), Vector2(0, 6)]
		piece.position = Vector2(i * TILE, 0.0)
		piece.color = colour
		add_child(piece)
		_cloth.append(piece)
	reset()


func reset() -> void:
	for i in tiles:
		_weave(i, true)
	for hole in holes:
		for i in range(hole.x, mini(hole.x + hole.y, tiles)):
			_weave(i, false)


## takes what lies between two global x
func unpick(from: float, to: float) -> void:
	var low := minf(from, to) - global_position.x
	var high := maxf(from, to) - global_position.x
	for i in range(maxi(ceili(low / TILE - 0.5), 0), mini(ceili(high / TILE - 0.5), tiles)):
		_weave(i, false)


## global x of the near and far side of the next hole at least this wide, INF when there is none
func gap_ahead(x: float, way: float, wide: float) -> Vector2:
	var step := int(signf(way))
	var i := floori((x - global_position.x) / TILE + 0.5 * step)
	var run := 0
	var near := 0
	while i >= 0 and i < tiles:
		if _cloth[i].visible:
			if run * TILE >= wide:
				break
			run = 0
		else:
			if run == 0:
				near = i
			run += 1
		i += step
	if run * TILE < wide or i < 0 or i >= tiles:
		return Vector2(INF, INF)
	var side := 0 if step > 0 else 1
	return Vector2(near + side, i + side) * TILE + Vector2.ONE * global_position.x


func ends_at(way: float) -> float:
	return global_position.x + (tiles * TILE if way > 0.0 else 0.0)


func _weave(i: int, there: bool) -> void:
	_shapes[i].set_deferred(&"disabled", not there)
	_cloth[i].visible = there
