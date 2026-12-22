class_name LevelRecording
extends RefCounted

const PART := "part"

var folder := ""

## marks its parts, leftovers of another try at the level never get in
var _id := randi()
var _parts: Dictionary[String, int] = {}
var _recorder: GhostRecorder
var _packing := BackgroundJob.new()
var _packed_scene := ""
# the newest parts, one flush writes two at most
var _newest := PackedStringArray()


func to_save() -> Dictionary:
	return {"id": _id, "parts": _parts}


func load_save(saved: Dictionary) -> void:
	_id = saved.id
	_parts.assign(saved.parts)


func restart() -> void:
	stop()
	_packing.finish()
	_id = randi()
	_parts.clear()
	_newest.clear()


func follow(level: Node, player: Player, with_things: bool) -> void:
	_recorder = GhostRecorder.new()
	_recorder.setup(player, level if with_things else null)
	_recorder.part_closed.connect(_pack.bind(level.scene_file_path))
	level.add_child(_recorder)


func write_packed() -> void:
	if not _packing.is_running():
		_write()


func flush() -> PackedStringArray:
	if is_instance_valid(_recorder):
		_recorder.close_part()
	_write()
	return _newest.duplicate()


func leave_scene() -> void:
	if is_instance_valid(_recorder):
		_recorder.close_part()
	stop()


func stop() -> void:
	if is_instance_valid(_recorder):
		_recorder.queue_free()
	_recorder = null


func finish() -> Dictionary[String, Array]:
	flush()
	var scenes: Dictionary[String, Array] = {}
	for scene in _parts:
		scenes[scene] = []
		for i in _parts[scene]:
			var part: Variant = SaveFile.read(_file(scene, i))
			if part is Dictionary and part.get("recording") == _id:
				scenes[scene].append(part.packed)
	return scenes


## in the background, a scene can have many parts
func cut_tries(scene: TryBook.Scene) -> BackgroundJob:
	flush()
	var files := PackedStringArray()
	for i in _parts.get(scene.path, 0):
		files.append(_file(scene.path, i))
	var job := BackgroundJob.new()
	job.start(TryCutter.new(scene.from, scene.to).cut.bind(files, _id))
	return job


func remove_leftovers() -> void:
	var counted := PackedStringArray()
	for scene in _parts:
		for i in _parts[scene]:
			counted.append(_file(scene, i))
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == PART and not counted.has(folder.path_join(file)):
			DirAccess.remove_absolute(folder.path_join(file))


func _pack(part: RecordingPart, scene: String) -> void:
	_write()
	_packed_scene = scene
	_packing.start(part.pack)


func _write() -> void:
	var packed: Variant = _packing.finish()
	if packed == null:
		return
	var index: int = _parts.get(_packed_scene, 0)
	var file := _file(_packed_scene, index)
	if SaveFile.write(file, {"recording": _id, "packed": packed}):
		_parts[_packed_scene] = index + 1
		_newest = (_newest + PackedStringArray([file])).slice(-2)


func _file(scene: String, index: int) -> String:
	return folder.path_join("%s.%d.%s" % [SavedRun.short_name(scene), index, PART])
