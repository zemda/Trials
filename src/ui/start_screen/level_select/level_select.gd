extends MenuPage

signal level_focused(level: LevelInfo)
signal level_chosen(path: String)
signal run_continued(run: SavedRun)

const LOCKED_TEXT := "locked"
const SAVED_TEXT := " (in progress)"
const COMING_TEXT := "loading %d %%"
const FAILED_TEXT := "try again"

var _picked_path := ""
var _picked_button: Button
## what is not there yet, and what is written beside it
var _coming: Dictionary[LevelInfo, Label] = {}

@onready var _column: Control = $VBoxContainer
@onready var _footer: Control = $Footer
@onready var _prompt: SavedRunPrompt = $SavedRunPrompt
@onready var _levels: GridContainer = $VBoxContainer/ScrollContainer/LevelsGrid
@onready var _total: Label = $Footer/TotalLabel
@onready var _locked_note: Label = $VBoxContainer/LockedNote


func _ready() -> void:
	super()
	keys.is_blocked = _prompt.is_visible
	_prompt.continued.connect(run_continued.emit)
	_prompt.started_over.connect(func() -> void: level_chosen.emit(_picked_path))
	_prompt.back_pressed.connect(_on_prompt_closed)


func open() -> void:
	var first_open := _fill()
	_total.text = "Total " + GameManager.total_time().describe()
	super()
	if first_open != null:
		first_open.grab_focus()


func _process(_delta: float) -> void:
	for level: LevelInfo in _coming.keys():
		_describe(level, _coming[level])


func _describe(level: LevelInfo, note: Label) -> void:
	var packs := SceneChanger.packs
	if packs.is_there(level.path):
		_coming.erase(level)
		note.theme_type_variation = &""
		note.text = TimeFormat.best(GameManager.get_best_time_for_level(level.path))
		return
	_coming[level] = note
	var failed := packs.has_failed(level.path)
	note.theme_type_variation = &"" if failed else &"LockedLabel"
	note.text = FAILED_TEXT if failed else COMING_TEXT % int(packs.share(level.path) * 100.0)


func _pick(path: String, button: Button) -> void:
	if not SceneChanger.packs.is_there(path):
		SceneChanger.packs.try_again()
		return
	var saved := GameManager.saves.find(SavedRun.short_name(path))
	if saved == null:
		level_chosen.emit(path)
		return
	_picked_path = path
	_picked_button = button
	_show_list(false)
	_prompt.ask(saved)


func _on_prompt_closed() -> void:
	_show_list(true)
	_picked_button.grab_focus()


func _show_list(shown: bool) -> void:
	_column.visible = shown
	_footer.visible = shown


func _is_unlocked(path: String) -> bool:
	return DebugTools.enabled() or GameManager.progress.is_unlocked(path)


func _fill() -> Button:
	for child in _levels.get_children():
		_levels.remove_child(child)
		child.queue_free()
	_coming.clear()
	var first_open: Button = null
	_locked_note.hide()
	for i in LevelCatalog.levels.size():
		var level := LevelCatalog.levels[i]
		var unlocked := _is_unlocked(level.path)
		if not unlocked:
			_locked_note.show()
		var button := FocusMarkedButton.new()
		button.label = "%02d" % (i + 1)
		if unlocked:
			button.label += "  " + level.place
		if GameManager.saves.find(SavedRun.short_name(level.path)) != null:
			button.label += SAVED_TEXT
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not unlocked
		button.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_entered.connect(level_focused.emit.bind(level))
		button.pressed.connect(_pick.bind(level.path, button))
		_levels.add_child(button)

		var best := Label.new()
		if unlocked:
			_describe(level, best)
		else:
			best.theme_type_variation = &"LockedLabel"
			best.text = LOCKED_TEXT
		best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_levels.add_child(best)

		if unlocked and first_open == null:
			first_open = button
	return first_open
