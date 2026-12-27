class_name VistaPlane
extends SubViewport

const SHADER := preload("res://assets/shaders/depth/vista_plane.gdshader")
const LIFE_SHADER := preload("res://assets/shaders/depth/vista_life.gdshader")
const EDGE := 24.0
const ASLEEP := Vector2i(2, 2)
const CASTERS: Array[StringName] = [&"caster_0", &"caster_1"]
const CASTER_BASES: Array[StringName] = [&"caster_base_0", &"caster_base_1"]
const CASTER_SCALES: Array[StringName] = [&"caster_scale_0", &"caster_scale_1"]
const DRAWINGS: Array[StringName] = [&"drawing_0", &"drawing_1"]
const LAYS: Array[StringName] = [&"lay_0", &"lay_1"]

## repeats sideways, none leaves only what lives on the plane
@export var structure: Texture2D
@export var art_offset := Vector2.ZERO
## the art comes again above and below
@export var stacked := true
## px every storey of a stacked sheet is moved on by, a multiple of the distance of its columns
@export var storey_shift := 0.0
## too far for the shadows of the other planes
@export var distant := false
## part of the picture that stays with depth off
@export var still := false
## what stands for it then, one with things on it needs a drawing of them. It shows as painted, its light is in it
@export_file("*.png", "*.svg") var still_drawing := ""
@export var still_offset := Vector2.ZERO
## the blocks and things of the level shadow it, off for a hillside too far for that
@export var level_shadows := true
@export_range(0.01, 1.0, 0.005) var near_scale := 0.8
## apparent size of its back, the difference is how thick it is
@export_range(0.01, 1.0, 0.005) var far_scale := 0.78
## of its cut edges, the light comes on top
@export var side_tone := Color(0.5, 0.5, 0.5)
## samples between front and back, fewer are cheaper and lose the sides of thin things
@export_range(1, 32) var side_steps := 32

var base := Vector2.ZERO

var _sheet: ColorRect
var _materials: Array[ShaderMaterial] = []
var _casters: Array[VistaPlane] = []
var _tones := PackedColorArray()
var _lively := false
var _margin := 0.0
var _center := Vector2.ZERO


func _init() -> void:
	size = ASLEEP
	disable_3d = true
	transparent_bg = true
	gui_disable_input = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED


func build(context: DepthContext, casters: Array[VistaPlane]) -> void:
	_casters = casters
	_lively = get_child_count() > 0
	for caster in casters:
		caster._margin = EDGE if caster._lively else 0.0
	var life := _material(LIFE_SHADER, context)
	for item: CanvasItem in find_children("*", "CanvasItem", true, false):
		if item is VistaMotes:
			item.material = _material(VistaMotes.MOTE, context)
		elif item.material == null:
			item.material = life
	var paint := _paint(context)
	if paint == null:
		return
	_sheet = ColorRect.new()
	_sheet.material = paint
	_put_under(_sheet)


# WebGL loses instance uniforms after a material with 8 or more textures, until its canvas ends
func _put_under(sheet: ColorRect) -> void:
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		add_child(sheet)
		move_child(sheet, 0)
		return
	var under := CanvasLayer.new()
	under.layer = -1
	under.follow_viewport_enabled = true
	under.add_child(sheet)
	add_child(under)


func shift(by: Vector2) -> void:
	for child in get_children():
		if child is Node2D or child is Control:
			child.position += by


func depth() -> float:
	return 1.0 / near_scale - 1.0


func follow(center: Vector2, half: Vector2, daylight: Color) -> void:
	_center = center
	size = size.max(Vector2i(((half + Vector2.ONE * _margin) * 2.0).ceil()) + Vector2i.ONE)
	base = (center * near_scale - half).floor() - Vector2.ONE * _margin
	canvas_transform = Transform2D(0.0, -base)
	if _sheet != null:
		_sheet.position = base
		_sheet.size = size
	for each in _materials:
		each.set_shader_parameter(&"view_center", center)
		each.set_shader_parameter(&"daylight", daylight)
		for i in _casters.size():
			each.set_shader_parameter(CASTER_BASES[i], _casters[i].base)


func wake(awake: bool) -> void:
	render_target_update_mode = UPDATE_ALWAYS if awake else UPDATE_DISABLED
	process_mode = PROCESS_MODE_INHERIT if awake else PROCESS_MODE_DISABLED
	if not awake:
		size = ASLEEP


func middle() -> Vector2:
	return _center * near_scale


func view_center() -> Vector2:
	return _center


func behind(world: Vector2) -> Vector2:
	return world - _center * (1.0 - near_scale)


func in_front(point: Vector2) -> Vector2:
	return point + _center * (1.0 - near_scale)


static func seen_from(thing: Node2D, world: Vector2) -> Vector2:
	var plane := thing.get_viewport() as VistaPlane
	return thing.to_local(plane.behind(world) if plane != null else world)


func _paint(context: DepthContext) -> ShaderMaterial:
	if structure == null:
		return null
	var paint := _face(SHADER, context)
	draw_into(paint)
	return paint


func draw_into(paint: ShaderMaterial, suffix := "") -> void:
	_tones = Sheet.shrink(structure)
	paint.set_shader_parameter("structure" + suffix, structure)
	paint.set_shader_parameter("lay" + suffix, _lay())
	paint.set_shader_parameter("tones" + suffix, _tones)


func draw_still(paint: ShaderMaterial, suffix: String) -> void:
	if still_drawing != "":
		structure = ResourceLoader.load(still_drawing, "", ResourceLoader.CACHE_MODE_IGNORE)
		art_offset = still_offset
		stacked = false
	draw_into(paint, suffix)


func _lay() -> Vector4:
	return Vector4(art_offset.x, art_offset.y, storey_shift, float(stacked) + (0.0 if _tones.is_empty() else 2.0))


func _face(shader: Shader, context: DepthContext) -> ShaderMaterial:
	var fresh := _material(shader, context)
	fresh.set_shader_parameter(&"far_scale", far_scale)
	fresh.set_shader_parameter(&"side_tone", side_tone)
	fresh.set_shader_parameter(&"max_steps", 0 if context.quality == DepthQuality.SIMPLE else side_steps)
	return fresh


func _material(shader: Shader, context: DepthContext) -> ShaderMaterial:
	var fresh := ShaderMaterial.new()
	fresh.shader = shader
	context.light.apply(fresh, context)
	if not level_shadows:
		fresh.set_shader_parameter(&"front_mask", null)
		fresh.set_shader_parameter(&"shapes", null)
	fresh.set_shader_parameter(&"near_scale", near_scale)
	for i in _casters.size():
		fresh.set_shader_parameter(CASTERS[i], _casters[i].get_texture())
		fresh.set_shader_parameter(CASTER_SCALES[i], _casters[i].near_scale)
		fresh.set_shader_parameter(DRAWINGS[i], _casters[i].structure)
		fresh.set_shader_parameter(LAYS[i], _casters[i]._lay())
	_materials.append(fresh)
	return fresh
