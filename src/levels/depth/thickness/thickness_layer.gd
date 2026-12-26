class_name ThicknessLayer
extends ScreenQuad

const SHADER := preload("res://assets/shaders/depth/thickness.gdshader")

@export var palette: Texture2D
@export var face_detail: Texture2D
## Tile seams drawn down the side faces every this many cells, 0 for none.
@export var seam_every := 0.0
@export var light_radius := 96.0
## Cells the face march walks per pixel on the simple quality.
@export_range(1, 24) var simple_cells := 10
## Cells whose picture is a thing of its own and no block, they get no side faces.
@export var bare: Array[Rect2i] = []
## Cells of a second material, their faces carry `other_detail`.
@export var other_cells: Array[Rect2i] = []
@export var other_detail: Texture2D

var _light: PlaceLight
var _mask := BackgroundJob.new()


# red is block, green the second material, blue the cells to the nearest block
func begin(context: DepthContext) -> void:
	var grid := context.grid
	var block := grid.solid_image()
	var other := Image.create_empty(grid.size.x, grid.size.y, false, Image.FORMAT_R8)
	for cells in other_cells:
		if cells.has_area():
			other.fill_rect(Rect2i(cells.position - grid.first_cell, cells.size), Color.WHITE)
	for cells in bare:
		var local := Rect2i(cells.position - grid.first_cell, cells.size)
		block.fill_rect(local, Color.BLACK)
		other.fill_rect(local, Color.BLACK)
	_mask.start(_paint_mask.bind(block, other), true)


func build(context: DepthContext) -> void:
	light_source = context.player
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("solid_mask", ImageTexture.create_from_image(_mask.finish()))
	shader_material.set_shader_parameter("grid_origin", context.grid.world_origin)
	shader_material.set_shader_parameter("cell_size", float(SolidGrid.TILE))
	shader_material.set_shader_parameter("back_scale", context.back_scale)
	shader_material.set_shader_parameter("palette", palette)
	shader_material.set_shader_parameter("face_detail", face_detail)
	shader_material.set_shader_parameter("other_detail", other_detail)
	shader_material.set_shader_parameter("seam_every", seam_every)
	shader_material.set_shader_parameter("light_radius", light_radius)
	if context.light != null:
		_light = context.light
		_light.apply(shader_material, context)
		shader_material.set_shader_parameter("place_gain", context.light.edge_gain)
	if context.quality == DepthQuality.SIMPLE:
		shader_material.set_shader_parameter("max_cells", simple_cells)


# runs on a worker thread
static func _paint_mask(block: Image, other: Image) -> Image:
	var width := block.get_width()
	var far := Image.create_from_data(width, block.get_height(), false, Image.FORMAT_R8, _distances(block.get_data(), width))
	return SolidGrid.woven(block, other, far)


# the two sweeps read across the ends of the rows
static func _distances(block: PackedByteArray, width: int) -> PackedByteArray:
	var count := block.size()
	var far := PackedByteArray()
	far.resize(count)
	far.fill(255)
	for i in mini(width + 1, count):
		if block[i] != 0:
			far[i] = 0
	for i in range(width + 1, count):
		far[i] = 0 if block[i] != 0 else mini(254, mini(mini(far[i - 1], far[i - width]), mini(far[i - width - 1], far[i - width + 1]))) + 1
	for i in range(count - width - 2, -1, -1):
		var here := far[i]
		if here > 1:
			far[i] = mini(here, mini(254, mini(mini(far[i + 1], far[i + width]), mini(far[i + width - 1], far[i + width + 1]))) + 1)
	return far


func _follow_view() -> void:
	super()
	if _light != null and _light.daylight != null:
		shader_material.set_shader_parameter("daylight", _light.daylight_at((_picture * view_center(get_viewport())).y))
