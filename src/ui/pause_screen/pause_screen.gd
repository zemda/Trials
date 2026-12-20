extends CanvasLayer

@onready var _control_node = $Control
@onready var _continue_button = $Control/CenterContainer/Menu/VBoxContainer/ContinueButton
@onready var _guide_button = $Control/CenterContainer/Menu/VBoxContainer/GuideButton
@onready var _settings_button = $Control/CenterContainer/Menu/VBoxContainer/SettingsButton
@onready var _restart_button = $Control/CenterContainer/Menu/VBoxContainer/RestartButton
@onready var _mainmenu_button = $Control/CenterContainer/Menu/VBoxContainer/MainButton
@onready var _quit_button = $Control/CenterContainer/Menu/VBoxContainer/QuitButton
@onready var _settings_container = $SettingsScreen

const GUIDE_VIEWER := preload("res://ui/pause_screen/guide/GuideViewer.tscn")


var _buttons: Array = []
var _guide: GuideLeg
var _current_button_index: int = 0
var _is_paused: bool = false
var _in_pause_screen_context: bool = false


func _ready() -> void:
	add_to_group("pause_screen")
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Panel.visible = false
	_control_node.visible = false
	
	_continue_button.pressed.connect(_on_continue_pressed)
	_guide_button.pressed.connect(_on_guide_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_restart_button.pressed.connect(_on_restart_pressed)
	_mainmenu_button.pressed.connect(_on_mainmenu_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	
	


func _input(event: InputEvent) -> void:
	if _is_paused and not _settings_container.visible:
		if event.is_action_pressed("ui_up"):
			_navigate_up()
		if event.is_action_pressed("ui_down"):
			_navigate_down()
		if event.is_action_pressed("ui_accept"):
			_press_current_button()


func _navigate_up() -> void:
	_current_button_index = (_current_button_index - 1) % _buttons.size()
	if _current_button_index < 0:
		_current_button_index = _buttons.size() - 1
	_update_button_focus()


func _navigate_down() -> void:
	_current_button_index = (_current_button_index + 1) % _buttons.size()
	_update_button_focus()


func _press_current_button() -> void:
	if _current_button_index >= 0 and _current_button_index < _buttons.size():
		_buttons[_current_button_index].emit_signal("pressed")


func _update_button_focus() -> void:
	for button in _buttons:
		button.focus_mode = Control.FOCUS_NONE
		button.text = "  %s  " % _label_of(button)
	
	var focused: Button = _buttons[_current_button_index]
	focused.focus_mode = Control.FOCUS_ALL
	focused.grab_focus()
	focused.text = "> %s <" % _label_of(focused)


func _label_of(button: Button) -> String:
	return button.text.strip_edges().trim_prefix(">").trim_suffix("<").strip_edges()


func show_pause_screen() -> void:
	$Panel.visible = true
	_is_paused = true
	_control_node.visible = true
	_guide = _guide_here()
	_guide_button.visible = _guide != null
	_buttons = [_continue_button, _guide_button, _settings_button, _restart_button, _mainmenu_button, _quit_button].filter(
			func(button: Button) -> bool: return button.visible)
	
	_control_node.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(_control_node, "modulate:a", 1.0, 0.2)
	
	_current_button_index = 0
	_update_button_focus()


func hide_pause_screen(animation: bool = true) -> void:
	$Panel.visible = false
	_is_paused = false
	if _settings_container.visible:
		_settings_container.hide_settings()
		_in_pause_screen_context = false
	
	if animation:
		var tween = create_tween()
		tween.tween_property(_control_node, "modulate:a", 0.0, 0.2)
		await tween.finished
	
	_control_node.visible = false


func _on_continue_pressed() -> void:
	GameManager.resume_game()


func _guide_here() -> GuideLeg:
	var level := get_tree().get_first_node_in_group("level_manager") as LevelManager
	return Guide.leg_for(level) if level else null


func _on_guide_pressed() -> void:
	hide_pause_screen(false)
	var viewer: GuideViewer = GUIDE_VIEWER.instantiate()
	get_tree().root.add_child(viewer)
	viewer.watch(_guide, get_tree().get_first_node_in_group("level_manager"), GameManager.get_player())


func _on_settings_pressed() -> void:
	_control_node.visible = false
	_settings_container.show_settings()
	_in_pause_screen_context = true


func _on_settings_closed() -> void:
	if _in_pause_screen_context:
		_control_node.visible = true
		_current_button_index = _buttons.find(_settings_button)
		_update_button_focus()
		_control_node.visible = true
	

func _on_restart_pressed() -> void:
	GameManager.restart_game()


func _on_mainmenu_pressed() -> void:
	hide_pause_screen(false)
	GameManager.go_to_main_menu()


func _on_quit_pressed() -> void:
	get_tree().quit()
