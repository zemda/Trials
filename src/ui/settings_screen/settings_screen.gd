extends Control

signal settings_closed

@onready var _tabs: TabContainer = $VBoxContainer/TabContainer
@onready var _panels: Array[SettingsPanel] = _find_panels()


func _ready() -> void:
	visible = false
	$VBoxContainer/BottomButtons/ApplyButton.pressed.connect(_on_apply_pressed)
	$VBoxContainer/BottomButtons/ResetButton.pressed.connect(_on_reset_pressed)
	$VBoxContainer/BottomButtons/BackButton.pressed.connect(hide_settings)


func show_settings() -> void:
	for panel in _panels:
		panel.show_saved()
	visible = true
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	_tabs.get_tab_bar().grab_focus()


func hide_settings() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	visible = false
	settings_closed.emit()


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
