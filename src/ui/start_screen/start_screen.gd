extends CanvasLayer

const SAVED_RUN_ROW := preload("res://ui/start_screen/saved_run/SavedRunRow.tscn")
const TITLE_ANCHOR := Vector2(112.0, 120.0)
const TITLE_ZOOM := 1.0
const TITLE_SIDE := 206.0
const TITLE_ROWS := 138.0
# the moon and the name, nothing near hangs over them
const TITLE_CALM := Rect2(0.0, 0.0, 230.0, 120.0)
const DIMMED := 0.8
const TITLE_DELAY := 0.3
const TITLE_FADE := 0.6

@onready var world: WorldWindow = $World
@onready var scrim: ColorRect = $Scrim
@onready var main_container = $Control/CenterContainer
@onready var settings_container = $Control/SettingsContainer
@onready var stats_container = $Control/StatsContainer
@onready var leaderboard_container = $Control/TaloLeaderboardContainer
@onready var level_select = $Control/LevelSelect
@onready var saved_run_prompt: SavedRunPrompt = $Control/SavedRunPrompt
@onready var control = $Control

@onready var new_game_button = $Control/CenterContainer/VBoxContainer/NewGameButton
@onready var level_select_button = $Control/CenterContainer/VBoxContainer/LevelSelectButton
@onready var settings_button = $Control/CenterContainer/VBoxContainer/SettingsButton
@onready var stats_button = $Control/CenterContainer/VBoxContainer/StatsButton
@onready var leaderboard_button = $Control/CenterContainer/VBoxContainer/LeaderboardButton
@onready var quit_button = $Control/CenterContainer/VBoxContainer/QuitButton

@onready var dropped_run_note: Label = $Control/CenterContainer/VBoxContainer/DroppedRunNote

@onready var version_label = $Control/VersionLabel

var _in_start_screen_context: bool = true

var _buttons: Array = []
var _current_button_index: int = 0
var _in_main_menu: bool = false


func _ready() -> void:
	add_to_group("ui_screen")
	
	new_game_button.pressed.connect(_on_new_game_pressed)
	level_select_button.pressed.connect(show_level_select)
	settings_button.pressed.connect(show_settings)
	stats_button.pressed.connect(show_stats)
	leaderboard_button.pressed.connect(show_leaderboard)
	quit_button.pressed.connect(_on_quit_pressed)
	
	_buttons = [new_game_button, level_select_button, settings_button, stats_button, leaderboard_button, quit_button]
	_offer_saved_runs()
	
	show_main_menu()
	
	settings_container.settings_closed.connect(_on_settings_closed)
	
	settings_container.visible = false
	stats_container.visible = false
	leaderboard_container.visible = false
	
	stats_container.back_pressed.connect(_on_back_from_stats_pressed)
	leaderboard_container.back_pressed.connect(_on_back_from_leaderboard_pressed)
	level_select.back_pressed.connect(_on_back_from_level_select_pressed)
	level_select.level_focused.connect(world.visit)
	level_select.level_chosen.connect(_on_level_chosen)
	level_select.run_continued.connect(_continue_run)
	saved_run_prompt.continued.connect(_continue_run)
	saved_run_prompt.started_over.connect(_start_new_game)
	saved_run_prompt.closed.connect(_on_prompt_closed)
	
	version_label.text = VersionInfo.get_full_version_string()
	
	var last_played := GameManager.session
	if last_played != null and last_played.mode == RunSession.Mode.SINGLE_LEVEL and last_played.is_finished():
		show_level_select()
	else:
		control.modulate.a = 0.0
		create_tween().tween_property(control, "modulate:a", 1.0, TITLE_FADE).set_delay(TITLE_DELAY)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		world.hurry()
	if not _in_main_menu:
		return
	if event.is_action_pressed("ui_up"):
		_navigate_up()
	elif event.is_action_pressed("ui_down"):
		_navigate_down()
	elif event.is_action_pressed("ui_accept"):
		_press_current_button()
	else:
		return
	# the focused button would take the same key again
	get_viewport().set_input_as_handled()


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


func show_main_menu() -> void:
	main_container.visible = true
	version_label.visible = true
	_in_main_menu = true
	world.come_close(TITLE_ANCHOR, TITLE_ZOOM, TITLE_SIDE, TITLE_ROWS, TITLE_CALM)
	world.visit(LevelCatalog.levels[0])
	_dim(0.0)
	
	leaderboard_container.visible = false
	stats_container.visible = false
	settings_container.visible = false
	level_select.visible = false
	
	var tween = create_tween()
	tween.tween_property(main_container, "modulate", Color(1, 1, 1, 1), 0.3).from(Color(1, 1, 1, 0))
	
	_current_button_index = 0
	_update_button_focus()


func hide_main_menu() -> void:
	_in_main_menu = false
	
	var tween = create_tween()
	tween.tween_property(main_container, "modulate", Color(1, 1, 1, 0), 0.12)
	tween.tween_callback(func(): main_container.visible = false)


func _dim(to: float) -> void:
	create_tween().tween_property(scrim, "color:a", to, 0.3)


func show_settings() -> void:
	_in_start_screen_context = true
	_in_main_menu = false
	
	hide_main_menu()
	hide_stats()
	hide_leaderboard()
	version_label.visible = false
	_dim(DIMMED)
	settings_container.show_settings()


func _on_settings_closed() -> void:
	if _in_start_screen_context:
		await get_tree().create_timer(0.1).timeout
		show_main_menu()


func show_stats() -> void:
	_in_main_menu = false
	GameManager.load_times()
	
	hide_main_menu()
	stats_container.visible = true
	stats_container.update_stats()
	version_label.visible = false
	_dim(DIMMED)
	
	var tween = create_tween()
	tween.tween_property(stats_container, "position", Vector2.ZERO, 0.3).from(Vector2(-get_viewport().get_visible_rect().size.x, 0))


func show_leaderboard() -> void:
	_in_main_menu = false
	GameManager.load_times()
	
	hide_main_menu()
	
	leaderboard_container.position = Vector2(-get_viewport().get_visible_rect().size.x, 0)
	leaderboard_container.visible = true
	leaderboard_container.initialize()
	version_label.visible = false
	_dim(DIMMED)
	
	var tween = create_tween()
	tween.tween_property(leaderboard_container, "position", Vector2.ZERO, 0.3)


func hide_stats() -> void:
	var tween = create_tween()
	tween.tween_property(stats_container, "position", Vector2(-get_viewport().get_visible_rect().size.x, 0), 0.3)
	tween.tween_callback(func(): stats_container.visible = false)


func hide_leaderboard() -> void:
	var tween = create_tween()
	tween.tween_property(leaderboard_container, "position", Vector2(-get_viewport().get_visible_rect().size.x, 0), 0.3)
	tween.tween_callback(func(): leaderboard_container.visible = false)


func hide_all_screens() -> void:
	_in_main_menu = false
	main_container.visible = false
	settings_container.visible = false
	stats_container.visible = false
	leaderboard_container.visible = false
	level_select.visible = false
	control.visible = false
	
	_in_start_screen_context = false


func show_level_select() -> void:
	hide_main_menu()
	version_label.visible = false
	world.step_back()
	level_select.open()


# the full run and the level left last, other levels ask when they are picked
func _offer_saved_runs() -> void:
	dropped_run_note.visible = GameManager.saves.drop_unfit()
	var offered: Array[RunSession.Mode] = []
	for run in GameManager.saves.saved_runs():
		if run.session.mode in offered:
			continue
		var row: SavedRunRow = SAVED_RUN_ROW.instantiate()
		new_game_button.add_sibling(row)
		new_game_button.get_parent().move_child(row, dropped_run_note.get_index() + 1 + offered.size())
		row.show_run(run)
		row.button.pressed.connect(_continue_run.bind(run))
		_buttons.insert(offered.size(), row.button)
		offered.append(run.session.mode)


# read again, another window may have played on or finished it
func _continue_run(run: SavedRun) -> void:
	var newest := GameManager.saves.find(run.place())
	hide_all_screens()
	if newest == null:
		GameManager.go_to_main_menu()
	else:
		await world.leave(newest.scene)
		GameManager.continue_run(newest)


func _on_new_game_pressed() -> void:
	var saved := GameManager.saves.find(SavedRun.FULL_RUN_PLACE)
	if saved == null:
		_start_new_game()
		return
	_in_main_menu = false
	main_container.visible = false
	saved_run_prompt.ask(saved)


func _start_new_game() -> void:
	hide_all_screens()
	await world.leave(LevelCatalog.first())
	GameManager.start_full_run()


func _on_prompt_closed() -> void:
	show_main_menu()
	_current_button_index = _buttons.find(new_game_button)
	_update_button_focus()


func _on_level_chosen(path: String) -> void:
	hide_all_screens()
	await world.leave(path)
	GameManager.start_single_level(path)


func _on_quit_pressed() -> void:
	GameManager.quit_game()


func _on_back_from_stats_pressed() -> void:
	hide_stats()
	show_main_menu()


func _on_back_from_leaderboard_pressed() -> void:
	hide_leaderboard()
	show_main_menu()


func _on_back_from_level_select_pressed() -> void:
	show_main_menu()
