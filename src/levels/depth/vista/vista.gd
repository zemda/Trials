class_name Vista
extends ScreenQuad
## The world behind the play plane, sheet behind sheet. The sheets are drawn one texel per world pixel, so a bigger screen costs next to nothing.

const SHADER := preload("res://assets/shaders/depth/vista.gdshader")
const PLANES: Array[StringName] = [&"plane_0", &"plane_1", &"plane_2", &"plane_3", &"plane_4"]
const SHIFTS: Array[StringName] = [&"shift_0", &"shift_1", &"shift_2", &"shift_3", &"shift_4"]
const FIGURE_SIZE := 9.0

## world rectangle it shows in, its edges belong under solid ground
@export var region := Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6)

## from the nearest to the farthest
var planes: Array[VistaPlane] = []

var _player: Node2D
var _player_before_tick := Vector2.ZERO
var _margin := Vector2.ZERO
var _half := Vector2i.ZERO
var _awake := false


func _init() -> void:
	process_physics_priority = -1


func _physics_process(_delta: float) -> void:
	if is_instance_valid(_player):
		_player_before_tick = _player.global_position


func build(context: DepthContext) -> void:
	_player = context.player
	if context.light == null:
		context.light = PlaceLight.new()
	for child in get_children():
		if child is VistaPlane:
			planes.push_front(child)
	for i in planes.size():
		var casters := planes.slice(i if planes[i].distant else maxi(i - 2, 0), i)
		planes[i].build(context, casters)
		for caster in casters:
			_margin = _margin.max((context.light.slope * (planes[i].depth() - caster.depth()) * caster.near_scale).abs())
		shader_material.set_shader_parameter(PLANES[i], planes[i].get_texture())
	shader_material.shader = SHADER
	shader_material.set_shader_parameter(&"region", Vector4(region.position.x, region.position.y, region.end.x, region.end.y))
	shader_material.set_shader_parameter(&"solid_mask", context.grid.to_texture())
	shader_material.set_shader_parameter(&"grid_origin", context.grid.world_origin)
	shader_material.set_shader_parameter(&"cell_size", float(SolidGrid.TILE))


func _follow_view() -> void:
	super()
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	_wake(visible and region.intersects(view))
	if not _awake:
		return
	var center := view.get_center()
	_half = _half.max(Vector2i((view.size * 0.5 + _margin).ceil()) + Vector2i.ONE)
	var figure := Vector3(FAR_AWAY, FAR_AWAY, 0.0)
	if is_instance_valid(_player):
		var fraction := Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0
		var feet := _player_before_tick.lerp(_player.global_position, fraction)
		figure = Vector3(feet.x, feet.y - CHEST_HEIGHT, FIGURE_SIZE)
	for i in planes.size():
		planes[i].follow(center, _half, figure)
		shader_material.set_shader_parameter(SHIFTS[i], center * planes[i].near_scale - planes[i].base)


func _wake(awake: bool) -> void:
	if awake == _awake:
		return
	_awake = awake
	for plane in planes:
		plane.render_target_update_mode = SubViewport.UPDATE_ALWAYS if awake else SubViewport.UPDATE_DISABLED
		plane.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
