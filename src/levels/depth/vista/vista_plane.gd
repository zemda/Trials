class_name VistaPlane
extends SubViewport
## One sheet of the world behind the play plane, drawn at the size of its texels. Children live on it in texels of the sheet.

const SHADER := preload("res://assets/shaders/depth/vista_plane.gdshader")
const LIFE_SHADER := preload("res://assets/shaders/depth/vista_life.gdshader")
const CASTERS: Array[StringName] = [&"caster_0", &"caster_1"]
const CASTER_BASES: Array[StringName] = [&"caster_base_0", &"caster_base_1"]
const CASTER_SCALES: Array[StringName] = [&"caster_scale_0", &"caster_scale_1"]

## repeats sideways, none leaves only what lives on the plane
@export var structure: Texture2D
@export var art_offset := Vector2.ZERO
## the art comes again above and below
@export var stacked := true
## too far for the shadows of the other planes
@export var distant := false
@export_range(0.01, 1.0, 0.005) var near_scale := 0.8
## apparent size of its back, the difference is how thick it is
@export_range(0.01, 1.0, 0.005) var far_scale := 0.78

## texel in the upper left corner
var base := Vector2.ZERO

var _sheet: ColorRect
var _materials: Array[ShaderMaterial] = []
var _casters: Array[VistaPlane] = []
var _center := Vector2.ZERO


func _init() -> void:
	disable_3d = true
	transparent_bg = true
	gui_disable_input = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED


## the casters are the planes in front of it that shadow it
func build(context: DepthContext, casters: Array[VistaPlane]) -> void:
	_casters = casters
	var life := _material(LIFE_SHADER, context)
	for item: CanvasItem in find_children("*", "CanvasItem", true, false):
		if item is VistaMotes:
			item.material = _material(VistaMotes.MOTE, context)
		elif item.material == null:
			item.material = life
	if structure == null:
		return
	var paint := _material(SHADER, context)
	paint.set_shader_parameter(&"structure", structure)
	paint.set_shader_parameter(&"art_offset", art_offset)
	paint.set_shader_parameter(&"stacked", stacked)
	paint.set_shader_parameter(&"far_scale", far_scale)
	if context.quality == DepthQuality.SIMPLE:
		paint.set_shader_parameter(&"max_steps", 0)
	_sheet = ColorRect.new()
	_sheet.material = paint
	add_child(_sheet)
	move_child(_sheet, 0)


func depth() -> float:
	return 1.0 / near_scale - 1.0


## looks at the part of the sheet behind the view, the figure throws a shadow on it
func follow(center: Vector2, half: Vector2i, figure: Vector3) -> void:
	_center = center
	size = half * 2
	base = (center * near_scale).floor() - Vector2(half)
	canvas_transform = Transform2D(0.0, -base)
	if _sheet != null:
		_sheet.position = base
		_sheet.size = size
	for each in _materials:
		each.set_shader_parameter(&"view_center", center)
		each.set_shader_parameter(&"figure", figure)
		for i in _casters.size():
			each.set_shader_parameter(CASTER_BASES[i], _casters[i].base)


## the point of the sheet in the middle of the view
func middle() -> Vector2:
	return _center * near_scale


## the point of the sheet that is seen behind a point of the play plane
func behind(world: Vector2) -> Vector2:
	return world - _center * (1.0 - near_scale)


func _material(shader: Shader, context: DepthContext) -> ShaderMaterial:
	var fresh := ShaderMaterial.new()
	fresh.shader = shader
	context.light.apply(fresh, context)
	fresh.set_shader_parameter(&"near_scale", near_scale)
	for i in _casters.size():
		fresh.set_shader_parameter(CASTERS[i], _casters[i].get_texture())
		fresh.set_shader_parameter(CASTER_SCALES[i], _casters[i].near_scale)
	_materials.append(fresh)
	return fresh
