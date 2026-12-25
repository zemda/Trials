class_name SavedGhost
extends RefCounted

const FOLDER := "user://ghosts"


static func path_for(level: String) -> String:
	return FOLDER.path_join(SavedRun.short_name(level) + ".save")


static func tape_for(scene: String) -> GhostTape:
	var saved := _read(LevelCatalog.level_of(scene))
	if saved.is_empty() or not saved.scenes.has(scene):
		return null
	return GhostTape.new(saved.scenes[scene])


static func offer(level: String, time: float, recording: LevelRecording) -> void:
	var saved := _read(level)
	if not saved.is_empty() and saved.time <= time:
		return
	var scenes := recording.finish()
	if not scenes.is_empty():
		var info := LevelCatalog.find(level)
		var course := info.course if info != null else ""
		SaveFile.write(path_for(level), {"version": RecordingPart.VERSION, "course": course, "time": time, "scenes": scenes})


static func _read(level: String) -> Dictionary:
	var saved: Variant = SaveFile.read(path_for(level))
	if not saved is Dictionary or not is_same(saved.get("version"), RecordingPart.VERSION):
		return {}
	var info := LevelCatalog.find(level)
	if info != null and not info.fits_ghost(str(saved.get("course", ""))):
		_drop(level)
		return {}
	return saved


static func _drop(level: String) -> void:
	for file: String in [path_for(level), path_for(level) + SaveFile.TEMP]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
