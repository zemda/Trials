extends Control

signal level_chosen(path: String)
signal back_pressed

const LOCKED_TEXT := "locked"
const DIM := Color(0.62, 0.62, 0.64, 1)
const LOCKED := Color(0.32, 0.32, 0.35, 1)

@onready var _levels: GridContainer = $PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/LevelsGrid
@onready var _back_button: FocusMarkedButton = $PanelContainer/MarginContainer/VBoxContainer/BackButton


func _ready() -> void:
	_back_button.pressed.connect(back_pressed.emit)
	_back_button.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back_pressed.emit()


func open() -> void:
	var first_open := _fill()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	if first_open != null:
		first_open.grab_focus()


func _is_unlocked(path: String) -> bool:
	return DebugTools.enabled() or GameManager.progress.is_unlocked(path)


func _fill() -> Button:
	for child in _levels.get_children():
		_levels.remove_child(child)
		child.queue_free()
	var first_open: Button = null
	for level in LevelCatalog.levels:
		var unlocked := _is_unlocked(level.path)
		var button := FocusMarkedButton.new()
		button.label = level.title
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_color_override(&"font_disabled_color", LOCKED)
		button.disabled = not unlocked
		button.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(level_chosen.emit.bind(level.path))
		_levels.add_child(button)

		var best := Label.new()
		best.add_theme_color_override(&"font_color", DIM if unlocked else LOCKED)
		best.add_theme_font_size_override(&"font_size", 12)
		best.text = TimeFormat.best(GameManager.get_best_time_for_level(level.path)) if unlocked else LOCKED_TEXT
		best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_levels.add_child(best)

		if unlocked and first_open == null:
			first_open = button
	return first_open
