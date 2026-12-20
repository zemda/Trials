class_name BackWallLayer
extends ScreenQuad

const SHADER := preload("res://assets/shaders/depth/back_wall.gdshader")

@export var wall_texture: Texture2D
@export var erosion: Texture2D
## How far from rock the wall reaches into open space, in cells.
@export var reach := 4
@export_range(0.0, 1.0) var ragged := 0.35
@export var fog_color := Color(0.04, 0.035, 0.08)
@export_range(0.0, 1.0) var fog := 0.3
@export_range(0.0, 2.0) var brightness := 0.62
## the line along the edge of the wall
@export var rim_color := Color(0.13, 0.125, 0.23)
## the glow of the player on the wall
@export var light_color := Color(0.09, 0.085, 0.13)


func build(context: DepthContext) -> void:
	light_source = context.player
	var coverage := WallCoverage.new()
	coverage.reach = reach
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("wall_mask", ImageTexture.create_from_image(coverage.build(context)))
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
