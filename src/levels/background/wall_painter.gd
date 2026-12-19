class_name WallPainter
extends ViewQuad

const SHADER: Shader = preload("res://assets/shaders/background_scenery.gdshader")
const MAX_ZONES := 4
const VIEW_MARGIN := 32.0

static var _mouth_rows: Dictionary[Texture2D, Vector2i] = {}

var _zones: Array[Rect2] = []
var _outside := false
var _layers := PackedVector2Array()
var _mouth := Vector2i.ZERO


func _init() -> void:
	super(SHADER)


func paint(theme: BackgroundTheme, zones: Array[Rect2], outside: bool, pattern_shift: float) -> void:
	var painted := shader_material()
	theme.apply(painted)
	_layers = theme.params[&"layers"]
	_mouth = _rows_of(theme.params[&"mouth_tex"])
	_zones = zones.slice(0, MAX_ZONES)
	_outside = outside
	var packed := PackedVector4Array()
	packed.resize(MAX_ZONES)
	for i in _zones.size():
		packed[i] = Vector4(_zones[i].position.x, _zones[i].position.y, _zones[i].end.x, _zones[i].end.y)
	painted.set_shader_parameter(&"zones", packed)
	painted.set_shader_parameter(&"zone_count", _zones.size())
	painted.set_shader_parameter(&"cave_outside", outside)
	painted.set_shader_parameter(&"pattern_shift", pattern_shift)


func set_time(seconds: float) -> void:
	shader_material().set_shader_parameter(&"scenery_time", seconds)


func fills(view: Rect2) -> bool:
	return _depth_range(view, _layers[0]).x >= _mouth.y


func shows(view: Rect2) -> bool:
	for layer in _layers:
		if _depth_range(view, layer).y >= _mouth.x:
			return true
	return false


func _depth_range(view: Rect2, layer: Vector2) -> Vector2:
	var q := Rect2(view.position + view.get_center() * (layer.x - 1.0), view.size).grow(VIEW_MARGIN)
	var low := -1.0e7
	var high := -1.0e7
	for zone in _zones:
		var z := Rect2(zone.position * layer.x, zone.size * layer.x)
		low = maxf(low, minf(minf(q.position.x - z.position.x, z.end.x - q.end.x), minf(q.position.y - z.position.y, z.end.y - q.end.y)))
		high = maxf(high, minf(minf(q.end.x - z.position.x, z.end.x - q.position.x), minf(q.end.y - z.position.y, z.end.y - q.position.y)))
	if _outside:
		return Vector2(-high, -low) + Vector2.ONE * layer.y
	return Vector2(low, high) + Vector2.ONE * layer.y


static func _rows_of(mouth: Texture2D) -> Vector2i:
	if not _mouth_rows.has(mouth):
		_mouth_rows[mouth] = Vector2i(mouth.get_image().get_used_rect().position.y, mouth.get_height())
	return _mouth_rows[mouth]
