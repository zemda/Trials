@tool
extends RefCounted
## Splits an exported web build into a base and the packs the levels name, each with only what those before it lack.

const PackFile := preload("res://addons/tight_pack/pack_file.gd")
const FileNeeds := preload("res://addons/tight_pack/file_needs.gd")
const LEVELS := "res://core/run/levels.tres"
const LIST := "res://world_packs.json"
const ROOT := "res://project.godot"
const PART := ".part"
const HASH_SIGNS := 10

var _pack := PackFile.new()
## file of the project to what the export made of it
var _made: Dictionary[String, PackedStringArray] = {}


func split(page: String) -> Error:
	var whole := page.get_basename() + ".pck"
	var error := _pack.open(whole)
	if error != OK:
		return error
	_find_sources()
	var levels: Array = load(LEVELS).get(&"levels")
	var shares := _share_out(levels)
	var folder := page.get_base_dir()
	var listed: Array[Dictionary] = []
	for name: String in shares:
		if name.is_empty():
			continue
		var entry := _write_world(folder, name, shares[name])
		if entry.is_empty():
			return ERR_FILE_CANT_WRITE
		listed.append(entry)
	var list := JSON.stringify({"packs": listed, "scenes": _scene_hashes(levels)})
	error = _write(whole + PART, shares[""], {LIST: list.to_utf8_buffer()})
	if error != OK:
		return error
	var before := FileAccess.get_size(whole)
	_pack = null
	error = DirAccess.rename_absolute(whole + PART, whole)
	if error == OK:
		_correct_size(page, whole.get_file(), before, FileAccess.get_size(whole))
		_ask_the_server(page.get_basename() + ".service.worker.js")
		_remove_old(folder, listed)
	print("WebPacks: base %.1f MB" % (FileAccess.get_size(whole) / 1e6))
	return error


func _find_sources() -> void:
	var named: Dictionary[String, bool] = {}
	for path in _pack.paths():
		var source := path.trim_suffix(".import").trim_suffix(".remap")
		if source.get_extension() == "gdc":
			source = source.get_basename() + ".gd"
		var made: PackedStringArray = _made.get_or_add(source, PackedStringArray())
		made.append(path)
		if path != source and path.get_extension() != "gdc":
			for target in _named_in(path):
				made.append(target)
				named[target] = true
		_made[source] = made
	for path in named:
		_made.erase(path)


## what an .import or .remap leads to
func _named_in(path: String) -> PackedStringArray:
	var remap := ConfigFile.new()
	remap.parse(_pack.bytes_of(path).get_string_from_utf8())
	var found := PackedStringArray()
	for key in remap.get_section_keys("remap"):
		if key.begins_with("path") and _pack.has(remap.get_value("remap", key)):
			found.append(remap.get_value("remap", key))
	return found


## name of the pack to all that lies in it, the base has none
func _share_out(levels: Array) -> Dictionary[String, PackedStringArray]:
	var needs := FileNeeds.new(_made.keys())
	var worlds: Dictionary[String, Dictionary] = {}
	var apart: Dictionary[String, bool] = {}
	for level: Resource in levels:
		if not level.get(&"pack").is_empty():
			apart[level.resource_path] = true
	for level: Resource in levels:
		if apart.has(level.resource_path):
			worlds.get_or_add(level.get(&"pack"), {}).merge(needs.closure(needs.of(level.resource_path), apart))
	var roots := PackedStringArray([ROOT])
	for file in _made:
		if not worlds.values().any(func(world: Dictionary) -> bool: return world.has(file)):
			roots.append(file)
	var placed: Dictionary[String, bool] = {}
	var shares: Dictionary[String, PackedStringArray] = {"": _take(needs.closure(roots, apart), placed)}
	for name in worlds:
		shares[name] = _take(worlds[name], placed)
	return shares


func _take(files: Dictionary, placed: Dictionary[String, bool]) -> PackedStringArray:
	var taken := PackedStringArray()
	for file: String in files:
		for path in _made.get(file, PackedStringArray()):
			if not placed.has(path):
				placed[path] = true
				taken.append(path)
	taken.sort()
	return taken


func _write_world(folder: String, name: String, paths: PackedStringArray) -> Dictionary:
	var draft := folder.path_join(name + PART)
	if _write(draft, paths) != OK:
		return {}
	var sum := FileAccess.get_sha256(draft)
	var entry := {"name": name, "file": "%s-%s.pck" % [name, sum.left(HASH_SIGNS)], "bytes": FileAccess.get_size(draft), "sha256": sum}
	print("WebPacks: %s %.1f MB, %d files" % [entry.file, entry.bytes / 1e6, paths.size()])
	return entry if DirAccess.rename_absolute(draft, folder.path_join(entry.file)) == OK else {}


func _write(place: String, paths: PackedStringArray, more: Dictionary[String, PackedByteArray] = {}) -> Error:
	var packer := PCKPacker.new()
	var error := packer.pck_start(place)
	for path in paths:
		if error == OK:
			error = packer.add_file_from_buffer(path, _pack.bytes_of(path))
	for path in more:
		if error == OK:
			error = packer.add_file_from_buffer(path, more[path])
	return packer.flush() if error == OK else error


## a saved run asks for the file of its scene before the pack is there
func _scene_hashes(levels: Array) -> Dictionary[String, String]:
	var hashes: Dictionary[String, String] = {}
	for level: Resource in levels:
		if level.get(&"pack").is_empty():
			continue
		for scene: String in PackedStringArray([level.get(&"path")]) + level.get(&"acts") + level.get(&"epilogue"):
			var context := HashingContext.new()
			context.start(HashingContext.HASH_MD5)
			context.update(_pack.bytes_of(_named_in(scene + ".remap")[0]))
			hashes[scene] = context.finish().hex_encode()
	return hashes


## the page shows with it how far the base is
func _correct_size(page: String, pack: String, before: int, after: int) -> void:
	var size := "\"%s\":%d"
	_replace(page, size % [pack, before], size % [pack, after])


## else its worker may keep a base from before a release, whose packs are gone, until the next one
func _ask_the_server(worker: String) -> void:
	if FileAccess.file_exists(worker):
		_replace(worker, "self.fetch(event.request)", "self.fetch(event.request, { cache: 'no-cache' })")


func _replace(file: String, old: String, new: String) -> void:
	var text := FileAccess.get_file_as_string(file)
	if not text.contains(old):
		push_error("WebPacks: %s has no %s" % [file, old])
		return
	FileAccess.open(file, FileAccess.WRITE).store_string(text.replace(old, new))


## from an earlier export into the same folder
func _remove_old(folder: String, listed: Array[Dictionary]) -> void:
	for file in DirAccess.get_files_at(folder):
		for entry in listed:
			if file != entry.file and file.match(entry.name + "-*.pck"):
				DirAccess.remove_absolute(folder.path_join(file))
