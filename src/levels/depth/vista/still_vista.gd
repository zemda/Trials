class_name StillVista
extends ViewQuad
## The farthest sheets of a vista as one flat picture in its light, what is left of it with depth off.

const PICTURE: Shader = preload("res://assets/shaders/depth/still_vista.gdshader")
const MOST_SHEETS := 3
## how much of the calm of the vista darkens the whole picture, there is no mask to do it locally
const CALM_SHARE := 0.25

var _light: PlaceLight
var _region: Rect2
## rests while the picture fills the view, null when the walls of the level show through it
var _background: Background
var _share := 0.0
## the weather of the backdrop it hides
var _weather: LayerPainter


## null when no sheet of the vista is marked as still
static func of(vista: Vista, light: PlaceLight, background: Background) -> StillVista:
	var planes := vista.get_children().filter(func(child: Node) -> bool: return child is VistaPlane)
	var sheets: Array[VistaPlane] = []
	for plane: VistaPlane in planes:
		if plane.still and plane.structure != null and sheets.size() < MOST_SHEETS:
			sheets.push_front(plane)
	if sheets.is_empty():
		return null
	# nothing shows through the farthest sheet of a closed vista
	return StillVista.new(vista, sheets, light, background if vista.closed and sheets.back() == planes.front() else null)


func _init(vista: Vista, sheets: Array[VistaPlane], light: PlaceLight, background: Background) -> void:
	super(PICTURE)
	_light = light
	_region = vista.region
	_background = background
	z_index = vista.z_index - vista.still_under
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, _region)
	var scales := PackedFloat32Array()
	var alone: Array[bool] = []
	var lights := PackedColorArray()
	var hazes := PackedColorArray()
	for i in sheets.size():
		sheets[i].draw_still(shader_material(), "_%d" % i)
		scales.append(sheets[i].near_scale)
		alone.append(sheets[i].still_drawing != "")
		lights.append(light.light_on_still(sheets[i].near_scale))
		hazes.append(light.haze_on_still(sheets[i].near_scale))
	var painted := shader_material()
	painted.set_shader_parameter(&"count", sheets.size())
	painted.set_shader_parameter(&"closed", background != null)
	painted.set_shader_parameter(&"beyond", light.haze_shade)
	painted.set_shader_parameter(&"scales", scales)
	painted.set_shader_parameter(&"alone", alone)
	painted.set_shader_parameter(&"lights", lights)
	painted.set_shader_parameter(&"hazes", hazes)
	painted.set_shader_parameter(&"dim", vista.still_light * (1.0 - vista.calm * CALM_SHARE))
	painted.set_shader_parameter(&"region", Vector4(_region.position.x, _region.position.y, _region.end.x, _region.end.y))
	if background != null and (background.map_theme.rain.a > 0.0 or background.map_theme.lightning.a > 0.0):
		_weather = LayerPainter.new()
		_weather.paint_weather(background.map_theme, background.backdrop_height)
		add_child(_weather)


func _enter_tree() -> void:
	if _background != null or _light.daylight != null:
		RenderingServer.frame_pre_draw.connect(_follow_view)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_follow_view):
		RenderingServer.frame_pre_draw.disconnect(_follow_view)


func _follow_view() -> void:
	var view := DepthPlane.view_rect(get_viewport())
	if _light.daylight != null:
		shader_material().set_shader_parameter(&"daylight", _light.daylight_at(view.get_center().y))
	if _weather != null:
		_weather.set_time(Background.get_sky_time())
	if _background != null:
		var share := view.intersection(_region).get_area() / view.get_area()
		if share != _share:
			_background.cover(share - _share)
			_share = share
