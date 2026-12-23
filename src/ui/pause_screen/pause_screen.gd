extends CanvasLayer

@onready var _control_node = $Control
@onready var _continue_button = $Control/CenterContainer/Menu/VBoxContainer/ContinueButton
@onready var _guide_button = $Control/CenterContainer/Menu/VBoxContainer/GuideButton
@onready var _settings_button = $Control/CenterContainer/Menu/VBoxContainer/SettingsButton
@onready var _restart_button = $Control/CenterContainer/Menu/VBoxContainer/RestartButton
@onready var _mainmenu_button = $Control/CenterContainer/Menu/VBoxContainer/MainButton
@onready var _quit_button = $Control/CenterContainer/Menu/VBoxContainer/QuitButton
@onready var _saved_note: Label = $Control/CenterContainer/Menu/VBoxContainer/SavedNote
@onready var _settings_container = $SettingsScreen
@onready var _restart_prompt: RestartPrompt = $RestartPrompt
@onready var _saved_text := _saved_note.text

const GUIDE_VIEWER := preload("res://ui/pause_screen/guide/GuideViewer.tscn")
const SAVE_FAILED := "saving failed, this run is not saved"


var _buttons: Array = []
var _guide: GuideLeg
var _fade_tween: Tween
var _current_button_index: int = 0
var _is_paused: bool = false
var _in_pause_screen_context: bool = false
## leaving was held back once because the run cannot be saved
var _leave_warned := false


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
	_restart_prompt.confirmed.connect(GameManager.restart_game)
	_restart_prompt.closed.connect(_on_restart_prompt_closed)
	MenuKeys.attach(_control_node).back_requested.connect(_on_continue_pressed)
	
	


func _input(event: InputEvent) -> void:
	if not _is_paused or _settings_container.visible or _restart_prompt.visible:
		return
	if event.is_action_pressed("ui_up"):
		_navigate_up()
	elif event.is_action_pressed("ui_down"):
		_navigate_down()
	elif event.is_action_pressed("ui_accept"):
		# the focused button would take the same key again
		get_viewport().set_input_as_handled()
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
	
	var focused: Button = _buttons[_current_button_index]
	focused.focus_mode = Control.FOCUS_ALL
	focused.grab_focus()


func show_pause_screen() -> void:
	$Panel.visible = true
	_is_paused = true
	_control_node.visible = true
	_guide = _guide_here()
	_guide_button.visible = _guide != null
	_leave_warned = false
	_show_what_leaving_does()
	_buttons = [_continue_button, _guide_button, _settings_button, _restart_button, _mainmenu_button, _quit_button].filter(
			func(button: Button) -> bool: return button.visible)
	
	_control_node.modulate.a = 0
	_fade(1.0)
	
	_current_button_index = 0
	_update_button_focus()


func _show_what_leaving_does() -> void:
	var saves_run := GameManager.saves.is_keeping()
	_mainmenu_button.label = "Save and go to menu" if saves_run else "Main menu"
	_quit_button.label = "Save and quit" if saves_run else "Quit"
	if _leave_warned:
		_mainmenu_button.label = "Go to menu without saving"
		_quit_button.label = "Quit without saving"
	_saved_note.visible = saves_run
	var failed := GameManager.saves.has_failed()
	_saved_note.text = SAVE_FAILED if failed else _saved_text
	_saved_note.theme_type_variation = &"HudWarning" if failed else &"HudCaption"


# a run that cannot be saved is left only on the second press
func _may_leave() -> bool:
	if _leave_warned or GameManager.saves.keep():
		return true
	_leave_warned = true
	_show_what_leaving_does()
	return false


func hide_pause_screen(animation: bool = true) -> void:
	$Panel.visible = false
	_is_paused = false
	_restart_prompt.visible = false
	if _settings_container.visible:
		_in_pause_screen_context = false
		_settings_container.hide_settings()
	
	if animation:
		_fade(0.0).tween_callback(_control_node.hide)
		return
	if _fade_tween:
		_fade_tween.kill()
	_control_node.visible = false


# one at a time, a fade out still running must not hide the menu that is back
func _fade(alpha: float) -> Tween:
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_control_node, "modulate:a", alpha, 0.2)
	return _fade_tween


func _on_continue_pressed() -> void:
	GameManager.resume_game()


func _guide_here() -> GuideLeg:
	var level := get_tree().get_first_node_in_group(LevelManager.GROUP) as LevelManager
	return Guide.leg_for(level) if level else null


func _on_guide_pressed() -> void:
	hide_pause_screen(false)
	var viewer: GuideViewer = GUIDE_VIEWER.instantiate()
	get_tree().root.add_child(viewer)
	viewer.watch(_guide, get_tree().get_first_node_in_group(LevelManager.GROUP), GameManager.get_player())


func _on_settings_pressed() -> void:
	_control_node.visible = false
	get_tree().set_group(AbilityHud.GROUP, &"covered", true)
	_settings_container.show_settings()
	_in_pause_screen_context = true


func _on_settings_closed() -> void:
	get_tree().set_group(AbilityHud.GROUP, &"covered", false)
	if _in_pause_screen_context:
		_control_node.visible = true
		_current_button_index = _buttons.find(_settings_button)
		_update_button_focus()
		_control_node.visible = true
	

func _on_restart_pressed() -> void:
	_control_node.visible = false
	_restart_prompt.ask(GameManager.session)


func _on_restart_prompt_closed() -> void:
	_control_node.visible = true
	_current_button_index = _buttons.find(_restart_button)
	_update_button_focus()


func _on_mainmenu_pressed() -> void:
	if _may_leave():
		hide_pause_screen(false)
		GameManager.go_to_main_menu()


func _on_quit_pressed() -> void:
	if _may_leave():
		GameManager.quit_game()
