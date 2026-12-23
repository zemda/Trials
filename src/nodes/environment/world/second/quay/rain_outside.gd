class_name RainOutside
extends Node2D
## Rain that stays out of the rooms. Every child has caught_rain_outside.gdshader.

const TILE := 16.0
const OPEN := 1.0e6

## world x it begins to look for roofs at
@export var from_x := 0.0
## and world y, what lies above it is no roof
@export var from_y := -OPEN
## nothing falls before from_x
@export var dry_before := false


func _ready() -> void:
	_find_roofs.call_deferred()


func _find_roofs() -> void:
	var ground := LevelManager.of(self).get_node("Map/base") as TileMapLayer
	var used := ground.get_used_rect()
	var heights := PackedFloat32Array()
	heights.resize(used.size.x)
	heights.fill(OPEN)
	if dry_before:
		for column in clampi(floori(from_x / TILE) - used.position.x, 0, heights.size()):
			heights[column] = -OPEN
	for cell in ground.get_used_cells():
		var top := cell.y * TILE
		if cell.x * TILE >= from_x and top >= from_y and top < heights[cell.x - used.position.x]:
			heights[cell.x - used.position.x] = top
	var roofs := ImageTexture.create_from_image(Image.create_from_data(used.size.x, 1, false, Image.FORMAT_RF, heights.to_byte_array()))
	for swarm in find_children("*", "CaughtSwarm", false):
		var paint := (swarm as CaughtSwarm).material as ShaderMaterial
		paint.set_shader_parameter(&"roofs", roofs)
		paint.set_shader_parameter(&"first_column", float(used.position.x))
