class_name SavedGhost
extends RefCounted

const FOLDER := "user://ghosts"


static func path_for(level: String) -> String:
	return FOLDER.path_join(SavedRun.short_name(level) + ".save")


## null when the level has none
static func tape_for(level: String, scene: String) -> GhostTape:
	var saved := _read(level)
	if saved.is_empty() or not saved.scenes.has(scene):
		return null
	return GhostTape.new(saved.scenes[scene])


static func offer(level: String, time: float, recording: LevelRecording) -> void:
	var saved := _read(level)
	if not saved.is_empty() and saved.time <= time:
		return
	var scenes := recording.finish()
	if not scenes.is_empty():
		SaveFile.write(path_for(level), {"version": RecordingPart.VERSION, "time": time, "scenes": scenes})


static func _read(level: String) -> Dictionary:
	var saved: Variant = SaveFile.read(path_for(level))
	return saved if saved is Dictionary and saved.version == RecordingPart.VERSION else {}
