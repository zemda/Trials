class_name BackgroundPainters
extends RefCounted

const SKY_SHADER: Shader = preload("res://assets/shaders/night_sky.gdshader")
const VIEW_MARGIN := 32.0
const TINT_BLEND := 160.0

var sky_material: ShaderMaterial

var _host: ColorRect
var _sky: BackgroundTheme
var _layers: LayerPainter
var _walls: Array[WallPainter] = []
var _zones: Array[Rect2] = []
var _tint: CanvasModulate
var _tints := PackedColorArray([Color.WHITE, Color.WHITE])
var _picture := Transform2D.IDENTITY


func _init(host: ColorRect) -> void:
	_host = host


func has_walls() -> bool:
	return not _walls.is_empty()


func use_sky(theme: BackgroundTheme, overrides: Dictionary[StringName, Variant], sky_seed: float) -> void:
	if theme == _sky:
		return
	_sky = theme
	# the material saved in the scene is shared by every level, so each sky gets its own
	sky_material = ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	theme.apply(sky_material)
	for param in overrides:
		sky_material.set_shader_parameter(param, overrides[param])
	sky_material.set_shader_parameter(&"sky_seed", sky_seed)
	_host.material = sky_material
	_use_layers(theme, float(overrides.get(&"parallax_strength", theme.params.get(&"parallax_strength", 0.0))))


func use_height(height: float) -> void:
	sky_material.set_shader_parameter(&"backdrop_height", height)
	if _layers != null:
		_layers.shader_material().set_shader_parameter(&"backdrop_height", height)


func use_walls(outer: BackgroundTheme, inner: BackgroundTheme, zones: Array[Rect2], bounds: Array[Rect2], pattern_shift: float) -> void:
	var count := int(outer != null) + int(inner != null)
	while _walls.size() > count:
		_drop(_walls.pop_back())
		_host.material = sky_material
	while _walls.size() < count:
		var walls := WallPainter.new()
		walls.name = "Scenery" if _walls.is_empty() else "ZoneScenery"
		_host.add_child(walls, false, Node.INTERNAL_MODE_FRONT)
		_walls.append(walls)
	if outer != null:
		_walls[0].paint(outer, zones if inner == null else ([] as Array[Rect2]), true, bounds, pattern_shift)
	if inner != null:
		_walls[count - 1].paint(inner, zones, false, bounds, pattern_shift)


func use_tint(outside: Color, inside: Color, zones: Array[Rect2]) -> void:
	_zones = zones
	_tints = PackedColorArray([outside, inside])
	if outside == Color.WHITE and inside == Color.WHITE:
		if _tint != null:
			_drop(_tint.get_parent())
			_tint = null
		return
	if _tint == null:
		_tint = CanvasModulate.new()
		_tint.name = "LightTint"
		# below a plain node it still tints while the host hides
		var apart := Node.new()
		apart.add_child(_tint)
		_host.add_child(apart, false, Node.INTERNAL_MODE_BACK)


func hang(picture: Transform2D) -> void:
	_picture = picture
	var painted: Array[Material] = [sky_material]
	if _layers != null:
		painted.append(_layers.material)
	for walls in _walls:
		painted.append(walls.material)
	for one: ShaderMaterial in painted:
		one.set_shader_parameter(&"mirror_sum", picture.origin.y)


func show(view_center: Vector2, seconds: float) -> void:
	var rect := _picture * _host.get_global_rect()
	sky_material.set_shader_parameter(&"sky_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	sky_material.set_shader_parameter(&"sky_time", seconds)
	if _layers != null:
		_layers.set_time(seconds)
	for walls in _walls:
		walls.set_time(seconds)
	if not _walls.is_empty():
		_fit_walls(rect)
	if _tint != null:
		_tint.color = _tints[0].lerp(_tints[1], smoothstep(-TINT_BLEND, TINT_BLEND, ZoneArea.depth_in(_zones, _picture * view_center)))


func _use_layers(theme: BackgroundTheme, sky_parallax: float) -> void:
	if not theme.has_layers():
		if _layers != null:
			_drop(_layers)
			_layers = null
		return
	if _layers == null:
		_layers = LayerPainter.new()
		_layers.name = "Layers"
		_host.add_child(_layers, false, Node.INTERNAL_MODE_FRONT)
		_host.move_child(_layers, 0)
	_layers.paint(theme, sky_parallax)


# whatever walls hide the whole view get drawn by the host alone, so the view is filled once
func _fit_walls(rect: Rect2) -> void:
	var viewport := _host.get_viewport()
	var view := _picture * (viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect())
	var top := -1
	if rect.encloses(view.grow(VIEW_MARGIN)):
		for i in _walls.size():
			if _walls[i].fills(view):
				top = i
	for i in _walls.size():
		_walls[i].visible = i > top and _walls[i].shows(view)
	if _layers != null:
		_layers.visible = top < 0
	var wanted: Material = _walls[top].material if top >= 0 else sky_material
	if _host.material != wanted:
		_host.material = wanted


# out of the tree at once, so a new painter can take the name
func _drop(painter: Node) -> void:
	_host.remove_child(painter)
	painter.queue_free()
