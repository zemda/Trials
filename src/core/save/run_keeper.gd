class_name RunKeeper
extends Node
## keeps the run being played on disk, so however the game is left the run can go on later

const STATE := "state.save"
const RESCUED := ".rescued"
const AUTOSAVE_SECONDS := 2.0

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
	run.move_to(session.first_scene())
	_hold(run)
	_write_state(0.0)
	run.recording.remove_leftovers()


func resume(run: SavedRun) -> void:
	_let_go()
	_hold(run)


## whether the scene that was loaded goes on from where it was left
func _is_resuming() -> bool:
	return _run != null and _level == null and not _run.scene_state.is_empty()


func enter(level: LevelManager) -> void:
	if _run == null:
		return
	if _run.session.is_ranked() and not _run.session.has_finished(_run.scene):
		_run.recording.follow(level, GameManager.get_player(), GameOptions.ghost_enabled())
	if _is_resuming():
		level.load_state(_run.scene_state)
	_level = level
	_level.progressed.connect(_keep_state)
	_keep_state()


func tick(delta: float) -> void:
	_since_write += delta
	if _since_write >= AUTOSAVE_SECONDS and _level != null:
		# ahead of the clock until the next write, a killed game must not win time back
		_write_state(_setback() + AUTOSAVE_SECONDS)


## false when the run could not be written
func keep() -> bool:
	_keep_state()
	return not _failed


func has_failed() -> bool:
	return _failed


func keep_ghost(level: String, time: float) -> void:
	if _run != null:
		SavedGhost.offer(level, time, _run.recording)


## null when there is nothing to show
func cut_tries() -> BackgroundJob:
	if _run == null or _run.session.tries.dearest == null:
		return null
	return _run.recording.cut_tries(_run.session.tries.dearest)


## the scene is done, the run stands before the next one
func advance(next_scene: String) -> void:
	if _run == null:
		return
	_leave_level()
	_run.move_to(next_scene)
	_write_state(0.0)
	_run.recording.remove_leftovers()


## the last write, a level may still tick while the menu loads
func leave() -> void:
	if _run == null:
		return
	_run.recording.flush()
	_write_state(_setback())
	_let_go()


func finish() -> void:
	if _run != null:
		_remove_folder(_folder(_run.place()))
	_let_go()


func _hold(run: SavedRun) -> void:
	_run = run
	_run.recording.folder = _folder(run.place())
	_run.session.record.death_added.connect(_keep_state)


func _let_go() -> void:
	if _run != null:
		_run.recording.stop()
		_run.session.record.death_added.disconnect(_keep_state)
	_run = null
	_leave_level()
	_failed = false


func _leave_level() -> void:
	if _level != null:
		_level.progressed.disconnect(_keep_state)
	_level = null


# exact only while the clock stands, the next tick writes ahead again
func _keep_state() -> void:
	if _level != null:
		_write_state(_setback())
		_since_write = AUTOSAVE_SECONDS


func _setback() -> float:
	return 0.0 if _level == null or _run.session.has_finished(_run.scene) else _level.setback()


func _write_state(ahead: float) -> void:
	_since_write = 0.0
	if _level != null:
		_run.recording.write_packed()
		_run.scene_state = _level.save_state()
	_failed = not SaveFile.write(_state_file(_run.place()), _run.to_save(ahead))
	if _failed:
		push_warning("RunKeeper: cannot write " + _state_file(_run.place()))


# it may be closing, and files need one more frame to get into the browser
func _on_page_hidden() -> void:
	if _run == null:
		return
	var files := _run.recording.flush()
	files.append(_state_file(_run.place()))
	keep()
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
