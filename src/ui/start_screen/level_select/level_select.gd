extends Control

signal level_focused(level: LevelInfo)
signal level_chosen(path: String)
signal run_continued(run: SavedRun)
signal back_pressed

const LOCKED_TEXT := "locked"
const SAVED_TEXT := " (in progress)"

var _picked_path := ""
var _picked_button: Button

@onready var _panel: Control = $Panel
@onready var _prompt: SavedRunPrompt = $SavedRunPrompt
@onready var _levels: GridContainer = $Panel/ScrollContainer/LevelsGrid
@onready var _total: Label = $Panel/Footer/TotalLabel
@onready var _back_button: FocusMarkedButton = $Panel/Footer/BackButton


func _ready() -> void:
	_back_button.pressed.connect(back_pressed.emit)
	var keys := MenuKeys.attach(self)
	keys.back_requested.connect(back_pressed.emit)
	keys.is_blocked = _prompt.is_visible
	_prompt.continued.connect(run_continued.emit)
	_prompt.started_over.connect(func() -> void: level_chosen.emit(_picked_path))
	_prompt.closed.connect(_on_prompt_closed)


func open() -> void:
	var first_open := _fill()
	_total.text = "Total " + GameManager.total_time().describe()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	if first_open != null:
		first_open.grab_focus()


func _pick(path: String, button: Button) -> void:
	var saved := GameManager.saves.find(SavedRun.short_name(path))
	if saved == null:
		level_chosen.emit(path)
		return
	_picked_path = path
	_picked_button = button
	_panel.visible = false
	_prompt.ask(saved)


func _on_prompt_closed() -> void:
	_panel.visible = true
	_picked_button.grab_focus()


func _is_unlocked(path: String) -> bool:
	return DebugTools.enabled() or GameManager.progress.is_unlocked(path)


func _fill() -> Button:
	for child in _levels.get_children():
		_levels.remove_child(child)
		child.queue_free()
	var first_open: Button = null
	for i in LevelCatalog.levels.size():
		var level := LevelCatalog.levels[i]
		var unlocked := _is_unlocked(level.path)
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
		if not unlocked:
			best.theme_type_variation = &"LockedLabel"
		best.text = TimeFormat.best(GameManager.get_best_time_for_level(level.path)) if unlocked else LOCKED_TEXT
		best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_levels.add_child(best)

		if unlocked and first_open == null:
			first_open = button
	return first_open
