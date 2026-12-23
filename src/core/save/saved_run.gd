class_name SavedRun
extends RefCounted
## a run that can go on later, what was played so far and where it stands

## goes up with every change to what is saved, runs from before are dropped
const VERSION := 7
const FULL_RUN_PLACE := "run"

var session: RunSession
## the scene being played, a level can have several
var scene := ""
## of its file, a run cannot go on in a level that changed
var scene_hash := ""
## empty while the scene has not been entered yet
var scene_state := {}
var recording := LevelRecording.new()
var saved_at := 0.0


func _init(played: RunSession) -> void:
	session = played


static func short_name(path: String) -> String:
	return path.get_file().get_basename().to_lower()


## the full run and every level have a place of their own
func place() -> String:
	return FULL_RUN_PLACE if session.mode == RunSession.Mode.FULL_RUN else short_name(session.first_scene())


func title() -> String:
	return "full run" if session.mode == RunSession.Mode.FULL_RUN else LevelCatalog.find(scene).title


func describe() -> String:
	var facts := PackedStringArray([TimeFormat.clock(session.clock.time), "deaths %d" % session.record.total_deaths()])
	if session.mode == RunSession.Mode.FULL_RUN:
		facts.insert(0, LevelCatalog.find(scene).title)
	return "   ".join(facts)


func move_to(next: String) -> void:
	if session.has_next_act(scene):
		recording.leave_scene()
	else:
		recording.restart()
	scene = next
	scene_hash = _hash_of(next)
	scene_state = {}


## ahead is added to the clock, what continuing from here costs
func to_save(ahead: float) -> Dictionary:
	var saved_session := session.to_save()
	saved_session.clock.time += ahead
	return {
		"version": VERSION,
		"session": saved_session,
		"scene": scene,
		"scene_hash": scene_hash,
		"scene_state": scene_state,
		"recording": recording.to_save(),
		"saved_at": Time.get_unix_time_from_system(),
	}


## null for anything but a run saved by this version of the format
static func from_save(value: Variant) -> SavedRun:
	if not value is Dictionary or not is_same(value.get("version"), VERSION):
		return null
	var run := SavedRun.new(RunSession.from_save(value.session))
	run.scene = value.scene
	run.scene_hash = value.scene_hash
	run.scene_state = value.scene_state
	run.recording.load_save(value.recording)
	run.saved_at = value.saved_at
	return run


func still_fits() -> bool:
	if LevelCatalog.find(scene) == null or scene_hash != _hash_of(scene):
		return false
	var fresh := RunSession.full_run() if session.mode == RunSession.Mode.FULL_RUN else RunSession.single_level(scene)
	return session.route == fresh.route


# an exported scene lies somewhere else
static func _hash_of(path: String) -> String:
	var listed := SceneChanger.packs.hash_of(path)
	if not listed.is_empty():
		return listed
	var remap := ConfigFile.new()
	remap.load(path + ".remap")
	return FileAccess.get_md5(remap.get_value("remap", "path", path))
