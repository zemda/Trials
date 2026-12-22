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

var _light: PlaceLight


func build(context: DepthContext) -> void:
	light_source = context.player
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("solid_mask", context.grid.to_texture())
	shader_material.set_shader_parameter("grid_origin", context.grid.world_origin)
	shader_material.set_shader_parameter("cell_size", float(SolidGrid.TILE))
	shader_material.set_shader_parameter("back_scale", context.back_scale)
	shader_material.set_shader_parameter("palette", palette)
	shader_material.set_shader_parameter("face_detail", face_detail)
	shader_material.set_shader_parameter("seam_every", seam_every)
	shader_material.set_shader_parameter("light_radius", light_radius)
	if context.light != null:
		_light = context.light
		_light.apply(shader_material, context)
		shader_material.set_shader_parameter("place_gain", context.light.edge_gain)
	if context.quality == DepthQuality.SIMPLE:
		shader_material.set_shader_parameter("max_cells", simple_cells)


func _follow_view() -> void:
	super()
	if _light != null and _light.daylight != null:
		shader_material.set_shader_parameter("daylight", _light.daylight_at((_picture * view_center(get_viewport())).y))
