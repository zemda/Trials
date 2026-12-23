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


func build(context: DepthContext) -> void:
	light_source = context.player
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("solid_mask", _mask(context.grid))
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


func _mask(grid: SolidGrid) -> Texture2D:
	var image := grid.to_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	for cells in other_cells:
		var marked := Rect2i(cells.position - grid.first_cell, cells.size).intersection(Rect2i(Vector2i.ZERO, grid.size))
		for y in range(marked.position.y, marked.end.y):
			for x in range(marked.position.x, marked.end.x):
				image.set_pixel(x, y, image.get_pixel(x, y) + Color(0.0, 1.0, 0.0))
	for cells in bare:
		image.fill_rect(Rect2i(cells.position - grid.first_cell, cells.size), Color.BLACK)
	return ImageTexture.create_from_image(_with_distance(image))


## blue becomes how many cells away the nearest solid one is, slanted steps count as one
func _with_distance(image: Image) -> Image:
	var bytes := image.get_data()
	var width := image.get_width()
	var count := width * image.get_height()
	var far := PackedByteArray()
	far.resize(count)
	far.fill(255)
	for i in count:
		if bytes[3 * i] > 127:
			far[i] = 0
		elif i > width:
			far[i] = mini(254, mini(mini(far[i - 1], far[i - width]), mini(far[i - width - 1], far[i - width + 1]))) + 1
	for i in range(count - 1, -1, -1):
		if far[i] > 0 and i < count - width - 1:
			far[i] = mini(far[i], mini(254, mini(mini(far[i + 1], far[i + width]), mini(far[i + width - 1], far[i + width + 1]))) + 1)
		bytes[3 * i + 2] = far[i]
	return Image.create_from_data(width, image.get_height(), false, Image.FORMAT_RGB8, bytes)


func _follow_view() -> void:
	super()
	if _light != null and _light.daylight != null:
		shader_material.set_shader_parameter("daylight", _light.daylight_at((_picture * view_center(get_viewport())).y))
