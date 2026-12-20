extends Control

signal settings_closed

var _closing := false

@onready var _tabs: TabContainer = $VBoxContainer/TabContainer
@onready var _keybinds: KeybindPanel = $VBoxContainer/TabContainer/Controls
@onready var _panels: Array[SettingsPanel] = _find_panels()


func _ready() -> void:
	visible = false
	$VBoxContainer/BottomButtons/ApplyButton.pressed.connect(_on_apply_pressed)
	$VBoxContainer/BottomButtons/ResetButton.pressed.connect(_on_reset_pressed)
	$VBoxContainer/BottomButtons/BackButton.pressed.connect(hide_settings)
	var keys := MenuKeys.attach(self)
	keys.back_requested.connect(hide_settings)
	keys.tab_stepped.connect(_step_tab)
	keys.is_blocked = func() -> bool: return _keybinds.is_capturing()


func show_settings() -> void:
	for panel in _panels:
		panel.show_saved()
	visible = true
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	_focus_current_tab()


func hide_settings() -> void:
	if _closing:
		return
	_closing = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	visible = false
	_closing = false
	settings_closed.emit()


func _step_tab(direction: int) -> void:
	_tabs.current_tab = wrapi(_tabs.current_tab + direction, 0, _tabs.get_tab_count())
	_focus_current_tab()


func _focus_current_tab() -> void:
	var panel := _tabs.get_current_tab_control() as SettingsPanel
	if panel != null:
		panel.focus_first()
	else:
		_tabs.get_tab_bar().grab_focus()


func _find_panels() -> Array[SettingsPanel]:
	var panels: Array[SettingsPanel] = []
	for child in _tabs.get_children():
		if child is SettingsPanel:
			panels.append(child)
	return panels


func _on_apply_pressed() -> void:
	GameOptions.batch(func() -> void:
		for panel in _panels:
			panel.save())


func _on_reset_pressed() -> void:
	GameOptions.reset()
	for panel in _panels:
		panel.apply_saved()
		panel.show_saved()
