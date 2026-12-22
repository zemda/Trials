class_name EndMenu
extends GridContainer

signal play_again_pressed
signal level_select_pressed
signal main_menu_pressed
signal leaderboard_pressed

var reward: RewardChest

var _armed := false
var _left := false

@onready var _play_again: Button = $PlayAgain
@onready var _level_select: Button = $LevelSelect
@onready var _main_menu: Button = $MainMenu
@onready var _leaderboard: Button = $Leaderboard


func _ready() -> void:
	_play_again.pressed.connect(_leave.bind(play_again_pressed))
	_main_menu.pressed.connect(_leave.bind(main_menu_pressed))
	_level_select.pressed.connect(_step_aside.bind(level_select_pressed))
	_leaderboard.pressed.connect(_step_aside.bind(leaderboard_pressed))
	_leaderboard.visible = false
	_set_enabled(false)


func arm(with_leaderboard: bool) -> void:
	_leaderboard.visible = with_leaderboard
	_armed = true
	if reward != null:
		for button: Button in [_play_again, _level_select]:
			button.focus_neighbor_top = button.get_path_to(reward)
		reward.focus_neighbor_bottom = reward.get_path_to(_play_again)
	reopen()


func is_armed() -> bool:
	return _armed and not _left


func reopen() -> void:
	if not is_armed():
		return
	_set_enabled(true)
	_play_again.grab_focus()


func hold() -> void:
	_set_enabled(false)


func lock() -> void:
	_left = true
	hold()


func _leave(choice: Signal) -> void:
	lock()
	choice.emit()


func _step_aside(choice: Signal) -> void:
	hold()
	choice.emit()


func _set_enabled(enabled: bool) -> void:
	for button in _buttons():
		button.disabled = not enabled
		button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if reward != null:
		reward.set_available(enabled)


func _buttons() -> Array[Button]:
	return [_play_again, _level_select, _main_menu, _leaderboard]
