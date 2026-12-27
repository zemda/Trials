class_name Sheet
extends Resource
## made anew when the project runs with a changed drawing, commit both

const SUFFIX := ".sheet.res"
const MOST_TONES := 63
const TONES := &"tones"
const THIN_READ := &"thin_read"

# the loader thread and a level being played may hold the same drawing
static var _lock := Mutex.new()

## checksum of the drawing it was made from
@export var source := ""
## webp, its red names a tone
@export var texels: PackedByteArray
## see-through first, a hole has no name
@export var tones: PackedColorArray


static func shrink(drawing: Texture2D) -> PackedColorArray:
	var told := _told(drawing)
	if not told.is_empty():
		return told
	var sheet := _of(drawing.resource_path)
	var names := Image.new()
	if sheet == null or names.load_webp_from_buffer(sheet.texels) != OK or names.get_size() != Vector2i(drawing.get_size()):
		push_warning("%s stays in full colour and takes four times the memory" % drawing.resource_path)
		return PackedColorArray()
	names.convert(Image.FORMAT_R8)
	RenderingServer.texture_replace(drawing.get_rid(), RenderingServer.texture_2d_create(names))
	_lock.lock()
	drawing.set_meta(TONES, sheet.tones)
	_lock.unlock()
	return sheet.tones


# a copy to show as it is, shrink changes the loaded one for everybody
static func whole(drawing: Texture2D) -> Texture2D:
	if drawing == null or not ResourceLoader.exists(_place(drawing.resource_path)):
		return drawing
	return ResourceLoader.load(drawing.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)


# unseen_only leaves a drawing whole that some node shows as it is
static func shrink_all(scene: PackedScene, unseen_only := false) -> void:
	var state := scene.get_state()
	var has_own_depth := false
	for node in state.get_node_count():
		has_own_depth = has_own_depth or state.get_node_name(node) == DepthSpawner.DEPTH_NODE
	for node in state.get_node_count():
		if state.get_node_instance(node) != null:
			shrink_all(state.get_node_instance(node), unseen_only)
		for property in state.get_node_property_count(node):
			var value: Variant = state.get_node_property_value(node, property)
			if not unseen_only:
				_shrink_held(value)
			elif value is ShaderMaterial:
				_shrink_thin(value as ShaderMaterial)
			elif state.get_node_property_name(node, property) == &"map_theme" and not has_own_depth:
				var theme := value as BackgroundTheme
				for dressing: PackedScene in [theme.depth_scene, theme.foreground]:
					if dressing != null:
						shrink_all(dressing, true)
			elif not is_shown_whole(state, node, property):
				_shrink_held(value)


# a texture is drawn as it is, unless the node's own shader reads tones
static func is_shown_whole(state: SceneState, node: int, property: int) -> bool:
	if state.get_node_property_name(node, property) != &"texture":
		return false
	for other in state.get_node_property_count(node):
		if state.get_node_property_name(node, other) == &"material":
			var skin := state.get_node_property_value(node, other) as ShaderMaterial
			return skin == null or skin.shader == null or not _reads_tones(skin.shader.code)
	return true


static func _reads_tones(code: String) -> bool:
	if code.contains("uniform vec4 tones["):
		return true
	for line in code.split("\n"):
		if line.begins_with("#include") and _reads_tones((load(line.get_slice("\"", 1)) as ShaderInclude).code):
			return true
	return false


static func _told(drawing: Texture2D) -> PackedColorArray:
	_lock.lock()
	var told: PackedColorArray = drawing.get_meta(TONES, PackedColorArray())
	_lock.unlock()
	return told


# only once, a level being played may write to a material the next act shares
static func _shrink_thin(skin: ShaderMaterial) -> void:
	if not skin.has_meta(THIN_READ):
		skin.set_meta(THIN_READ, true)
		_shrink_held(skin.get_shader_parameter(&"thin"))


static func _shrink_held(value: Variant) -> void:
	if value is Texture2D and ResourceLoader.exists(_place((value as Texture2D).resource_path)):
		shrink(value)


static func _place(path: String) -> String:
	return path.get_basename() + SUFFIX


static func _of(path: String) -> Sheet:
	var place := _place(path)
	var sheet: Sheet = load(place) if ResourceLoader.exists(place) else null
	if not OS.has_feature("editor") or not FileAccess.file_exists(path):
		return sheet
	var drawn := FileAccess.get_md5(path)
	if sheet != null and sheet.source == drawn:
		return sheet
	var fresh := _made_from(path)
	if fresh != null:
		fresh.source = drawn
		_save(fresh, place)
	elif sheet != null:
		DirAccess.remove_absolute(place)
	return fresh


static func _made_from(path: String) -> Sheet:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	var words := image.get_data().to_int32_array()
	var names := PackedByteArray()
	names.resize(words.size())
	var sheet := Sheet.new()
	sheet.tones = [Color.TRANSPARENT]
	var known := {}
	var last := 0
	var its_name := 0
	for i in words.size():
		if words[i] != last:
			last = words[i]
			if not known.has(last):
				var tone := Color8(last & 0xFF, (last >> 8) & 0xFF, (last >> 16) & 0xFF, (last >> 24) & 0xFF)
				known[last] = 0 if tone.a < 0.5 else sheet.tones.size()
				if tone.a >= 0.5:
					sheet.tones.append(tone)
			its_name = known[last]
		names[i] = its_name
		if sheet.tones.size() > MOST_TONES + 1:
			push_warning("%s has more than %d colours, are its edges soft?" % [path, MOST_TONES])
			return null
	sheet.texels = Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_R8, names).save_webp_to_buffer()
	return sheet


## several runs and threads may do it at once, a half written file must not be seen
static func _save(sheet: Sheet, place: String) -> void:
	var draft := place.get_basename() + ".%d.%d.res" % [OS.get_process_id(), OS.get_thread_caller_id()]
	# without a path it gets a random name inside, so each save would differ
	sheet.take_over_path(place)
	if ResourceSaver.save(sheet, draft) == OK:
		DirAccess.rename_absolute(draft, place)
		print("%s is new, it belongs to the drawing" % place)
