class_name BackWallLayer
extends ScreenQuad

const SHADER := preload("res://assets/shaders/depth/back_wall.gdshader")
const THICKNESS := 0.965
const FIRST_LOOK: Array[Shader] = [WallPlane.WALL, WallPlane.WINDOW]

@export var wall_texture: Texture2D
@export var erosion: Texture2D
## How far from rock the wall reaches into open space, in cells.
@export var reach := 4
@export_range(0.0, 1.0) var ragged := 0.35
@export_range(0.0, 4.0) var brightness := 0.62
## the line along the edge of the wall
@export var rim_color := Color(0.13, 0.125, 0.23)
## how much of the light is taken away right behind everything the player has to see
@export_range(0.0, 1.0) var calm := 0.0
@export_group("Without a light")
@export var fog_color := Color(0.04, 0.035, 0.08)
@export_range(0.0, 1.0) var fog := 0.3
## the glow of the player on the wall
@export var light_color := Color(0.09, 0.085, 0.13)

var _lit := false


func prepare(context: DepthContext) -> void:
	_lit = context.light != null
	if not _lit:
		return
	var painted := _coverage(context)
	var read: Dictionary[Texture2D, Image] = {}
	for window in context.windows:
		if window.texture == null:
			window.cut(painted, context.grid, context.back_scale, read)
	var open: Image = painted.duplicate()
	for window in context.windows:
		if window.texture != null:
			window.cut(open, context.grid, context.back_scale, read)
	context.wall_scale = context.back_scale * THICKNESS
	context.front_mask = context.grid.to_texture_with(open.get_data(), painted.get_data())


func build(context: DepthContext) -> void:
	if _lit:
		_hang_sheet(context)
		return
	light_source = context.player
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("wall_mask", ImageTexture.create_from_image(_coverage(context)))
	shader_material.set_shader_parameter("wall_tex", wall_texture)
	shader_material.set_shader_parameter("erosion", erosion)
	shader_material.set_shader_parameter("grid_origin", context.grid.world_origin)
	shader_material.set_shader_parameter("cell_size", float(SolidGrid.TILE))
	shader_material.set_shader_parameter("wall_scale", context.back_scale)
	shader_material.set_shader_parameter("ragged", ragged)
	shader_material.set_shader_parameter("fog_color", fog_color)
	shader_material.set_shader_parameter("fog", fog)
	shader_material.set_shader_parameter("brightness", brightness)
	shader_material.set_shader_parameter("rim_color", rim_color)
	shader_material.set_shader_parameter("light_color", light_color)


func _coverage(context: DepthContext) -> Image:
	var coverage := WallCoverage.new()
	coverage.reach = reach
	return coverage.build(context)


func _hang_sheet(context: DepthContext) -> void:
	var sheet := WallPlane.new()
	sheet.layer = self
	sheet.near_scale = context.back_scale
	sheet.far_scale = context.wall_scale
	var view := Vista.new()
	view.calm = calm
	view.region = context.walled_area().grow(SolidGrid.TILE * 6.0)
	view.add_child(sheet)
	add_child(view)
	view.build(context)
	for window in context.windows:
		if window.texture != null:
			sheet.add_window(window, context)


func _draw() -> void:
	if not _lit:
		super()
