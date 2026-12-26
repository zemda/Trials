class_name FirstLook
extends SubViewport

const SIDE := 16
const FAR := 1.0e-4
const UNLIT_LAYER := 9
## one frame behind the act picture, and all of them
const SLICE_USEC := 100_000
const LIMIT_USEC := 4_000_000
const TOLD_AFTER_USEC := 200_000
const QUICK_USEC := 10_000
const MOST_AT_ONCE := 4
const QUADS: Array[StringName] = [&"Sprite2D", &"AnimatedSprite2D", &"TextureRect", &"ColorRect", &"TileMapLayer"]
const SHAPES: Array[StringName] = [&"Polygon2D", &"Line2D", &"MeshInstance2D", &"MultiMeshInstance2D", &"NinePatchRect", &"CPUParticles2D"]
const OWN_PLACE: Array[StringName] = [&"script", &"visible", &"position", &"rotation", &"scale", &"skew", &"transform", &"modulate", &"self_modulate", &"z_index", &"light_mask", &"visibility_layer", &"material", &"unique_name_in_owner"]
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,:;!?'\"()+-/%&"

# what this process has drawn, godot keeps its shaders ready
static var _drawn := {}

var _seen := {}
var _stand_ins: Dictionary[CanvasItem, String] = {}
var _lit := false
var _sharp := 1.0
var _group := CanvasGroup.new()
## where he starts, seen from the scene walked through
var _start := Vector2.ZERO


## one small stand-in for each way something in these scenes is drawn, the first draw of a shader takes up to 60 ms
static func of(scenes: Array, oversampling: float) -> FirstLook:
	var look := FirstLook.new()
	look._sharp = oversampling
	look._walk(scenes)
	return look


# the browser's engine has no such function, naming it outright stops the whole script there
static func is_needed() -> bool:
	return RenderingServer.has_method(&"get_rendering_device") and RenderingServer.call(&"get_rendering_device") != null


func _init() -> void:
	size = Vector2i(SIDE, SIDE)
	world_2d = World2D.new()
	add_child(_group)
	_add_quad(null, true)
	_add_strokes(null, false)
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	canvas_transform = Transform2D(0.0, Vector2.ONE * FAR, 0.0, Vector2.ONE * SIDE * 0.5)
	# else it is only drawn when the window is
	RenderingServer.viewport_set_parent_viewport(get_viewport_rid(), RID())
	for item in _stand_ins:
		RenderingServer.canvas_item_set_visible(item.get_canvas_item(), false)
	if _lit:
		var light := DirectionalLight2D.new()
		light.range_layer_min = 0
		light.range_layer_max = 0
		add_child(light)


## with a cold cache a shader takes up to 60 ms and all of them seconds, so they come in slices, what is left after the limit comes in play
func draw_all(tell: Callable) -> void:
	var from := Time.get_ticks_usec()
	var waiting := _waiting()
	if waiting.is_empty():
		return
	# they write down what they draw at the end of this frame
	await get_tree().process_frame
	var frame := Time.get_ticks_usec()
	var is_quick := true
	var many := 1
	var done := 0
	while done < waiting.size() and Time.get_ticks_usec() - from < LIMIT_USEC:
		if Time.get_ticks_usec() - frame > SLICE_USEC:
			if frame - from > TOLD_AFTER_USEC:
				tell.call(float(done) / waiting.size())
			await get_tree().process_frame
			frame = Time.get_ticks_usec()
		var begun := Time.get_ticks_usec()
		_draw_slice(waiting.slice(done, done + many))
		done += many
		is_quick = is_quick and Time.get_ticks_usec() - begun < QUICK_USEC
		many = mini(many * 2, MOST_AT_ONCE) if is_quick else 1


## each as [item, layer], first all without a light, few things stand in one
func _waiting() -> Array[Array]:
	var waiting: Array[Array] = []
	for layer: int in [UNLIT_LAYER, 0] if _lit else [UNLIT_LAYER]:
		for item in _stand_ins:
			if not _drawn.has([_stand_ins[item], layer]):
				waiting.append([item, layer])
	return waiting


func _draw_slice(slice: Array[Array]) -> void:
	var window := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_active(window, false)
	for layer: int in [UNLIT_LAYER, 0]:
		var shown := slice.filter(func(one: Array) -> bool: return one[1] == layer)
		if shown.is_empty():
			continue
		for one: Array in shown:
			RenderingServer.canvas_item_set_visible((one[0] as CanvasItem).get_canvas_item(), true)
			_drawn[[_stand_ins[one[0]], layer]] = true
		RenderingServer.viewport_set_canvas_stacking(get_viewport_rid(), world_2d.canvas, layer, 0)
		RenderingServer.viewport_set_update_mode(get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ONCE)
		RenderingServer.force_draw(false)
		for one: Array in shown:
			RenderingServer.canvas_item_set_visible((one[0] as CanvasItem).get_canvas_item(), false)
	RenderingServer.viewport_set_active(window, true)


func _walk(value: Variant, grouped := false) -> void:
	if value is Array:
		if not (value as Array).is_typed() or (value as Array).get_typed_builtin() == TYPE_OBJECT:
			for one: Variant in value:
				_walk(one, grouped)
	elif value is Dictionary:
		_walk((value as Dictionary).values(), grouped)
	elif value is Resource and _is_new([value, grouped]):
		if value is PackedScene:
			_walk_scene((value as PackedScene).get_state(), grouped)
		elif value is Script:
			_walk_script(value as Script, grouped)
		elif value is Material:
			_add_quad(value as Material, grouped)
		elif value is Shader:
			var material := ShaderMaterial.new()
			material.shader = value
			_add_quad(material, grouped)
		elif (value as Resource).get_script() != null:
			_walk_resource(value as Resource, grouped)


# a FIRST_LOOK constant names a shader that only code uses
func _walk_script(script: Script, grouped: bool) -> void:
	_walk(script.get_script_constant_map().values(), grouped)
	for property in script.get_script_property_list():
		if property.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
			_walk(script.get_property_default_value(property.name), grouped)
	_walk(script.get_base_script(), grouped)


func _walk_resource(resource: Resource, grouped: bool) -> void:
	_walk(resource.get_script(), grouped)
	for property in resource.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE and property.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
			_walk(resource.get(property.name), grouped)


func _walk_scene(state: SceneState, grouped: bool) -> void:
	var nodes: Array[Dictionary] = []
	var places := {}
	for i in state.get_node_count():
		var values := {}
		for k in state.get_node_property_count(i):
			values[state.get_node_property_name(i, k)] = state.get_node_property_value(i, k)
		var path := state.get_node_path(i)
		var place: Vector2 = places.get(state.get_node_path(i, true), Vector2.ZERO)
		if i > 0 and values.get(&"position") is Vector2:
			place += values[&"position"]
		places[path] = place
		nodes.append({nth = i, path = str(path), place = place, values = values})
	var starts_at: Variant = nodes[0].values.get(&"player_start_point")
	if starts_at is NodePath:
		_start = places.get(NodePath("./" + str(starts_at)), Vector2.ZERO)
	var groups: Array[String] = []
	var themes := {}
	for node in nodes:
		var values: Dictionary = node.values
		node.grouped = grouped or groups.any(func(group: String) -> bool: return node.path.begins_with(group))
		if state.get_node_type(node.nth) == &"CanvasGroup" or values.has(&"clip_children"):
			groups.append(node.path + "/")
		if values.has(&"theme"):
			themes[node.path] = values[&"theme"]
		# what has no place of its own is a backdrop or on the screen
		node.far = 0.0 if node.place == Vector2.ZERO else _start.distance_to(node.place)
	nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.far < b.far or a.far == b.far and a.nth < b.nth)
	for node in nodes:
		_start -= node.place
		_walk_node(state.get_node_type(node.nth), node.values, node.grouped)
		if state.get_node_type(node.nth) == &"Label":
			_write_letters(node.values, themes, node.path)
		_walk(state.get_node_instance(node.nth), node.grouped)
		_walk(node.values.values(), node.grouped)
		_start += node.place


func _walk_node(type: StringName, values: Dictionary, grouped: bool) -> void:
	var material := values.get(&"material") as Material
	_lit = _lit or ClassDB.is_parent_class(type, &"Light2D")
	if type == &"CanvasGroup" or values.has(&"clip_children"):
		_add_group(type, material, values)
	if type in QUADS:
		_add_quad(material, grouped)
	elif type in SHAPES:
		_add_shape(type, material, values, grouped)
	if (material != null or grouped) and _draws(values.get(&"script") as Script):
		_add_strokes(material, grouped)
	if material != null and type != &"" and type not in SHAPES:
		_add_quad(material, grouped)


func _is_new(key: Array) -> bool:
	if _seen.has(key):
		return false
	_seen[key] = true
	return true


func _look(material: Material) -> Variant:
	if material is ShaderMaterial:
		return (material as ShaderMaterial).shader
	if material is CanvasItemMaterial:
		var plain := material as CanvasItemMaterial
		return [plain.blend_mode, plain.light_mode, plain.particles_animation]
	return null


func _add_quad(material: Material, grouped: bool) -> void:
	var key := [&"quad", _look(material), grouped]
	if _is_new(key):
		_add(ColorRect.new(), material, grouped, key)


func _draws(script: Script) -> bool:
	return script != null and script.get_script_method_list().any(func(method: Dictionary) -> bool: return method.name == "_draw")


func _add_strokes(material: Material, grouped: bool) -> void:
	for way in Strokes.BARE_WAYS if material == null else Strokes.WAYS:
		var key := [&"strokes", _look(material), grouped, way]
		if _is_new(key):
			_add(Strokes.new(way), material, grouped, key)


func _add_group(type: StringName, material: Material, values: Dictionary) -> void:
	var key := [&"group", type, _look(material), values.get(&"clip_children")]
	if not _is_new(key):
		return
	var group := (CanvasGroup.new() if type == &"CanvasGroup" else Strokes.new(0)) as CanvasItem
	group.clip_children = values.get(&"clip_children", CanvasItem.CLIP_CHILDREN_DISABLED)
	group.add_child(Strokes.new(0))
	_add(group, material, false, key)
	_add_strokes(null, true)


func _add_shape(type: StringName, material: Material, values: Dictionary, grouped: bool) -> void:
	var key := [type, _look(material), grouped, values.has(&"texture"), values.has(&"vertex_colors"), values.get(&"mesh")]
	if not _is_new(key):
		return
	# particles draw themselves only once they fly
	var is_particles := type == &"CPUParticles2D"
	var shape := (MultiMeshInstance2D.new() if is_particles else ClassDB.instantiate(type)) as CanvasItem
	for property: StringName in values:
		if property not in OWN_PLACE:
			shape.set(property, values[property])
	if is_particles:
		(shape as MultiMeshInstance2D).multimesh = _one_of(_particle())
	elif type == &"MultiMeshInstance2D" and not values.has(&"multimesh"):
		(shape as MultiMeshInstance2D).multimesh = _one_of(QuadMesh.new())
	_add(shape, material, grouped, key)


# a letter costs its time the first time it is written, here that is the loader's
func _write_letters(values: Dictionary, themes: Dictionary, path: String) -> void:
	var theme := ThemeDB.get_default_theme()
	for above: String in themes:
		if path.begins_with(above):
			theme = themes[above]
	var settings := values.get(&"label_settings") as LabelSettings
	var font: Font = values.get(&"theme_override_fonts/font", _themed(theme, Theme.DATA_TYPE_FONT, &"font", values))
	var font_size: int = values.get(&"theme_override_font_sizes/font_size", _themed(theme, Theme.DATA_TYPE_FONT_SIZE, &"font_size", values))
	var outline: int = values.get(&"theme_override_constants/outline_size", _themed(theme, Theme.DATA_TYPE_CONSTANT, &"outline_size", values))
	if settings != null:
		font = settings.font if settings.font != null else font
		font_size = settings.font_size
		outline = settings.outline_size
	if not _is_new([font, font_size, outline]):
		return
	var line := TextLine.new()
	line.add_string(LETTERS, font, font_size)
	var paper := RenderingServer.canvas_item_create()
	line.draw(paper, Vector2.ZERO, Color.WHITE, _sharp)
	if outline > 0:
		line.draw_outline(paper, Vector2.ZERO, outline, Color.WHITE, _sharp)
	RenderingServer.free_rid(paper)


func _themed(theme: Theme, kind: Theme.DataType, item: StringName, values: Dictionary) -> Variant:
	var variation: StringName = values.get(&"theme_type_variation", &"Label")
	return theme.get_theme_item(kind, item, variation if theme.has_theme_item(kind, item, variation) else &"Label")


func _one_of(mesh: Mesh) -> MultiMesh:
	var one := MultiMesh.new()
	one.mesh = mesh
	one.instance_count = 1
	return one


# the mesh CPUParticles2D makes for itself
func _particle() -> ArrayMesh:
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE])
	parts[Mesh.ARRAY_TEX_UV] = parts[Mesh.ARRAY_VERTEX]
	parts[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	parts[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return mesh


func _add(item: CanvasItem, material: Material, grouped: bool, key: Array) -> void:
	item.material = material
	if item is Control:
		(item as Control).size = Vector2.ONE * SIDE
	(_group if grouped else self).add_child(item)
	_stand_ins[item] = str(key)


class Strokes extends Node2D:
	const LINE: PackedVector2Array = [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]
	const WAYS := 4
	const BARE_WAYS := 8

	var _way := 0

	func _init(way: int) -> void:
		_way = way

	func _draw() -> void:
		match _way:
			0: draw_rect(Rect2(0.0, 0.0, SIDE, SIDE), Color.WHITE)
			1: draw_colored_polygon(LINE, Color.WHITE, LINE)
			2: draw_polyline(LINE, Color.WHITE, 1.0)
			3: draw_line(Vector2.ZERO, Vector2.ONE, Color.WHITE, 1.0)
			4: draw_line(Vector2.ZERO, Vector2.ONE, Color.WHITE)
			5: draw_colored_polygon(LINE, Color.WHITE)
			6: draw_polyline(LINE, Color.WHITE)
			7: draw_multiline(LINE.slice(0, 2), Color.WHITE)
