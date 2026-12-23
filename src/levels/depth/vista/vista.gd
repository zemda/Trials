class_name Vista
extends ScreenQuad
## The world behind the play plane, sheet behind sheet. The sheets are drawn one texel per world pixel, so a bigger screen costs next to nothing.

const SHADER := preload("res://assets/shaders/depth/vista.gdshader")
const PLANES: Array[StringName] = [&"plane_0", &"plane_1", &"plane_2", &"plane_3", &"plane_4"]
const PLACES: Array[StringName] = [&"place_0", &"place_1", &"place_2", &"place_3", &"place_4"]

## world rectangle it shows in, its edges belong under solid ground
@export var region := EVERYWHERE
## px along its edges that something in the level hides, it sleeps until more of it is seen
@export var hidden_edge := 0.0
## where its sheets were laid out from, moves them with the place they were made for
@export var home := Vector2.ZERO
## nothing shows through its farthest sheet, the background rests while it fills the view
@export var closed := false
## how much of the light is taken away right behind everything the player has to see
@export_range(0.0, 1.0) var calm := 0.0
## darkens the picture left with depth off, where faint things of the play plane would drown in it
@export_range(0.0, 1.0) var still_light := 1.0
## how much lower that picture lies, so something of the level can darken it
@export var still_under := 0

## from the nearest to the farthest
var planes: Array[VistaPlane] = []

var _light: PlaceLight
var _awake := false
var _background: Background
# how much of the view it fills
var _share := 0.0


func build(context: DepthContext) -> void:
	_light = context.light
	_background = context.background if closed else null
	for child in get_children():
		if child is VistaPlane:
			planes.push_front(child)
	for i in planes.size():
		var casters := planes.slice(i if planes[i].distant else maxi(i - 2, 0), i)
		planes[i].shift(home * planes[i].near_scale)
		planes[i].build(context, casters)
		shader_material.set_shader_parameter(PLANES[i], planes[i].get_texture())
		_draw_after_the_others(planes[i])
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, region)
	shader_material.shader = SHADER
	shader_material.set_shader_parameter(&"region", Vector4(region.position.x, region.position.y, region.end.x, region.end.y))
	shader_material.set_shader_parameter(&"solid_mask", context.grid.to_texture())
	shader_material.set_shader_parameter(&"grid_origin", context.grid.world_origin)
	shader_material.set_shader_parameter(&"cell_size", float(SolidGrid.TILE))
	if calm > 0.0:
		shader_material.set_shader_parameter(&"calm", calm)
		shader_material.set_shader_parameter(&"calm_mask", CalmMask.paint(context.grid, context.watch.must_see()))


func _follow_view() -> void:
	super()
	var view := _picture * view_rect(get_viewport())
	_wake(not planes.is_empty() and is_visible_in_tree() and region.grow(-hidden_edge).intersects(view))
	_cover(view.intersection(region).get_area() / view.get_area() if _awake and modulate.a >= 1.0 else 0.0)
	if not _awake:
		return
	var center := view.get_center()
	var daylight := _light.daylight_at(center.y)
	for i in planes.size():
		planes[i].follow(center, view.size * 0.5, daylight)
		var base := planes[i].base
		var middle := planes[i].middle()
		shader_material.set_shader_parameter(PLACES[i], Vector4(base.x, base.y, middle.x, middle.y))


func _wake(awake: bool) -> void:
	if awake == _awake:
		return
	_awake = awake
	for plane in planes:
		plane.wake(awake)


func _cover(share: float) -> void:
	if share == _share or _background == null:
		return
	_background.cover(share - _share)
	_share = share


## the engine draws viewports in the order they were switched on, a shadow of this frame needs its caster drawn first
func _draw_after_the_others(plane: VistaPlane) -> void:
	RenderingServer.viewport_set_active(plane.get_viewport_rid(), false)
	RenderingServer.viewport_set_active(plane.get_viewport_rid(), true)
