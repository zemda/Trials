class_name Sheet
extends Resource
## The drawing of a plane in a quarter of its memory: one byte for every texel names a colour from a short list.
## Made from the drawing and saved next to it when the project runs with a new or changed drawing, both get committed.

const SUFFIX := ".sheet.res"
## as many as the shader takes, without the hole
const MOST_TONES := 63
const TONES := &"tones"

## checksum of the drawing it was made from
@export var source := ""
## webp, its red names a tone
@export var texels: PackedByteArray
## see-through first, a hole has no name
@export var tones: PackedColorArray


## swaps the pixels of a drawing for names of tones and returns the tones, none when it stays as it is
static func shrink(drawing: Texture2D) -> PackedColorArray:
	if drawing.has_meta(TONES):
		return drawing.get_meta(TONES)
	var sheet := _of(drawing.resource_path)
	var names := Image.new()
	if sheet == null or names.load_webp_from_buffer(sheet.texels) != OK or names.get_size() != Vector2i(drawing.get_size()):
		push_warning("%s stays in full colour and takes four times the memory" % drawing.resource_path)
		return PackedColorArray()
	names.convert(Image.FORMAT_R8)
	RenderingServer.texture_replace(drawing.get_rid(), RenderingServer.texture_2d_create(names))
	drawing.set_meta(TONES, sheet.tones)
	return sheet.tones


static func shrink_all(scene: PackedScene) -> void:
	var state := scene.get_state()
	for node in state.get_node_count():
		if state.get_node_instance(node) != null:
			shrink_all(state.get_node_instance(node))
		for property in state.get_node_property_count(node):
			var drawing: Variant = state.get_node_property_value(node, property)
			if drawing is Texture2D and ResourceLoader.exists(_place(drawing.resource_path)):
				shrink(drawing)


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


## several runs may do it at once, a half written file must not be seen
static func _save(sheet: Sheet, place: String) -> void:
	var draft := place.get_basename() + ".%d.res" % OS.get_process_id()
	# without a path it gets a random name inside and the same drawing never gives the same file
	sheet.take_over_path(place)
	if ResourceSaver.save(sheet, draft) == OK:
		DirAccess.rename_absolute(draft, place)
		print("%s is new, it belongs to the drawing" % place)
