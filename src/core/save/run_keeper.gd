class_name RunKeeper
extends Node
## keeps the run being played on disk, so however the game is left the run can go on later

const STATE := "state.save"
const PART := "part"
const RESCUED := ".rescued"
const AUTOSAVE_SECONDS := 2.0
const PART_SAMPLES := int(GhostRecorder.SAMPLE_RATE * 10.0)

var enabled := true

# an exported game shares the user folder with the project but not its level files
var _root := "user://editor_saves" if OS.has_feature("editor") else "user://saves"
var _run: SavedRun
var _level: LevelManager
var _since_write := 0.0
var _failed := false
var _page: WebPage


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(_root)
	if OS.has_feature("web"):
		_page = WebPage.new()
		_page.hidden.connect(_on_page_hidden)
		_page.shown.connect(_page.forget)
		_take_over(_page.take())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		leave()


## newest first
func saved_runs() -> Array[SavedRun]:
	var runs: Array[SavedRun] = []
	for place in DirAccess.get_directories_at(_root):
		var run := find(place)
		if run != null:
			runs.append(run)
	runs.sort_custom(func(a: SavedRun, b: SavedRun) -> bool: return a.saved_at > b.saved_at)
	return runs


## removes the runs this version of the game cannot go on with, true if there were any
func drop_unfit() -> bool:
	var dropped := false
	if enabled:
		for place in DirAccess.get_directories_at(_root):
			var run := find(place)
			if run == null or not run.still_fits():
				_remove_folder(_folder(place))
				dropped = true
	return dropped


func find(place: String) -> SavedRun:
	return SavedRun.from_save(SaveFile.read(_state_file(place))) if enabled else null


func is_keeping() -> bool:
	return _run != null


## a new run takes the place of the one saved there
func start(session: RunSession) -> void:
	_let_go()
	if not enabled or session.mode == RunSession.Mode.EDITOR:
		return
	var run := SavedRun.new(session)
	run.move_to(session.first_level())
	_hold(run)
	_write_state(0.0)
	_remove_uncounted_parts()


func resume(run: SavedRun) -> void:
	_let_go()
	_hold(run)


## whether the scene that was loaded goes on from where it was left
func is_resuming() -> bool:
	return _run != null and _level == null and not _run.scene_state.is_empty()


func enter(level: LevelManager) -> void:
	if _run == null:
		return
	if is_resuming():
		level.load_state(_run.scene_state)
		level.get_ghost_recorder().resume(_read_parts(), level)
	_level = level
	_level.progressed.connect(_keep_state)
	_keep_state()


func tick(delta: float) -> void:
	_since_write += delta
	if _since_write >= AUTOSAVE_SECONDS and _level != null:
		# ahead of the clock until the next write, a killed game must not win time back
		_write_state(_level.setback() + AUTOSAVE_SECONDS)


## false when the run could not be written
func keep() -> bool:
	if _level != null:
		_write_part()
		_keep_state()
	return not _failed


func has_failed() -> bool:
	return _failed


## the scene is done, the run stands before the next one
func advance(next_scene: String) -> void:
	if _run == null:
		return
	if _level != null and _run.is_in_this_level(next_scene):
		_write_part()
	_level = null
	_run.move_to(next_scene)
	_write_state(0.0)
	_remove_uncounted_parts()


## the last write, a level may still tick while the menu loads
func leave() -> void:
	keep()
	_let_go()


func finish() -> void:
	if _run != null:
		_remove_folder(_folder(_run.place()))
	_let_go()


func _hold(run: SavedRun) -> void:
	_run = run
	_run.session.record.death_added.connect(_keep_state)


func _let_go() -> void:
	if _run != null:
		_run.session.record.death_added.disconnect(_keep_state)
	_run = null
	_level = null
	_failed = false


# exact only while the clock stands, the next tick writes ahead again
func _keep_state() -> void:
	if _level != null:
		_write_state(_level.setback())
		_since_write = AUTOSAVE_SECONDS


func _write_state(ahead: float) -> void:
	_since_write = 0.0
	if _level != null:
		if _level.get_ghost_recorder().untaken() >= PART_SAMPLES:
			_write_part()
		_run.scene_state = _level.save_state()
	_failed = not SaveFile.write(_state_file(_run.place()), _run.to_save(ahead))
	if _failed:
		push_warning("RunKeeper: cannot write " + _state_file(_run.place()))


# counted by the next state, so a part without one is never read
func _write_part() -> void:
	var samples := _level.get_ghost_recorder().take_samples()
	if samples.is_empty():
		return
	var part := {"recording": _run.recording, "scene": _run.scene, "samples": samples}
	if SaveFile.write(_part_file(_run.scene, _run.recorded[_run.scene]), part):
		_run.recorded[_run.scene] += 1


# the recorder's own business what is in them
func _read_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for i in _run.recorded[_run.scene]:
		var part: Variant = SaveFile.read(_part_file(_run.scene, i))
		if part is Dictionary and part.get("recording") == _run.recording:
			parts.append(part.samples)
	return parts


func _remove_uncounted_parts() -> void:
	var counted := PackedStringArray()
	for scene in _run.recorded:
		for i in _run.recorded[scene]:
			counted.append(_part_file(scene, i))
	for file in DirAccess.get_files_at(_folder(_run.place())):
		var path := _folder(_run.place()).path_join(file)
		if file.get_extension() == PART and not counted.has(path):
			DirAccess.remove_absolute(path)


# it may be closing, and files need one more frame to get into the browser
func _on_page_hidden() -> void:
	keep()
	if _run == null:
		return
	var files := PackedStringArray([_state_file(_run.place())])
	var parts := _run.recorded[_run.scene]
	if parts > 0:
		files.append(_part_file(_run.scene, parts - 1))
	_page.store(files)


# what a closing page left counts if the files did not make it
func _take_over(files: Dictionary) -> void:
	var newer := false
	for path: String in files:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var copy := FileAccess.open(path + RESCUED, FileAccess.WRITE)
		copy.store_buffer(files[path])
		copy.close()
		if path.ends_with(STATE):
			var rescued := SavedRun.from_save(SaveFile.read(path + RESCUED))
			var saved := SavedRun.from_save(SaveFile.read(path))
			newer = rescued != null and (saved == null or rescued.saved_at > saved.saved_at)
	for path: String in files:
		if newer:
			DirAccess.rename_absolute(path + RESCUED, path)
		else:
			DirAccess.remove_absolute(path + RESCUED)


func _remove_folder(folder: String) -> void:
	var dir := DirAccess.open(folder)
	if dir != null:
		# such as .DS_Store, one left behind keeps the folder
		dir.include_hidden = true
		for file in dir.get_files():
			DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


func _folder(place: String) -> String:
	return _root.path_join(place)


func _state_file(place: String) -> String:
	return _folder(place).path_join(STATE)


func _part_file(scene: String, index: int) -> String:
	return _folder(_run.place()).path_join("%s.%d.%s" % [SavedRun.short_name(scene), index, PART])
