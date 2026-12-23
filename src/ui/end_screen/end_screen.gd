class_name EndScreen
extends Node

@export var leaderboard_scene: PackedScene

@onready var _vignette: Vignette = $Vignette
@onready var _staging: AnimationPlayer = %Staging
@onready var _subtitle: Label = %Subtitle
@onready var _summary: RunSummary = %Summary
@onready var _rows_scroll: ScrollContainer = %RowsScroll
@onready var _menu: EndMenu = %Menu
@onready var _level_select: Control = %LevelSelect
@onready var _rick_roll: RickRoll = %RickRoll
@onready var _layer: CanvasLayer = %UILayer
@onready var _ui: Control = %UI

var _session: RunSession


func _ready() -> void:
	# the one in the world takes his place
	GameManager.delete_player()
	_session = GameManager.session
	_show_world()
	_subtitle.text = _subtitle_text()
	_summary.show_session(_session, GameManager.total_time())
	_menu.reward = _vignette.chest
	_rows_scroll.focus_neighbor_bottom = _rows_scroll.get_path_to(_vignette.chest)
	_vignette.chest.focus_neighbor_top = _vignette.chest.get_path_to(_rows_scroll)
	_menu.play_again_pressed.connect(GameManager.restart_game)
	_menu.main_menu_pressed.connect(GameManager.go_to_main_menu)
	_menu.level_select_pressed.connect(_open_level_select)
	_menu.leaderboard_pressed.connect(_show_leaderboard)
	_level_select.back_pressed.connect(_return)
	_level_select.level_focused.connect(_vignette.world.visit)
	_level_select.level_chosen.connect(_play_level)
	_level_select.run_continued.connect(_continue_run)
	_vignette.chest.opened.connect(_on_reward_opened)
	_staging.animation_finished.connect(_on_staging_finished)


func _subtitle_text() -> String:
	match _session.mode:
		RunSession.Mode.SINGLE_LEVEL:
			var level := LevelCatalog.find(_session.first_scene())
			return (level.title if level != null else "the level") + " is behind you"
		RunSession.Mode.EDITOR:
			return "you made it out, the short way"
	var last := LevelCatalog.find(_session.record.levels[-1].path)
	if last == null or last.farewell == "":
		return "you made it out"
	return last.farewell + _falls_text(_session.record.deaths())


func _falls_text(falls: int) -> String:
	match falls:
		0:
			return ", and you never fell"
		1:
			return ", you fell once"
	return ", you fell %d times" % falls


func _on_staging_finished(animation: StringName) -> void:
	if animation == &"reveal":
		_menu.arm(_session.ranks_run_time() and not RunEnv.is_offline())
	else:
		_menu.reopen()


func _on_reward_opened() -> void:
	_menu.hold()
	_staging.play(&"twist")
	_rick_roll.launch()


# where the run ended
func _show_world() -> void:
	var level := LevelCatalog.find(_session.record.levels[-1].path)
	_vignette.show_level(level if level != null else LevelCatalog.levels[0])


func _open_level_select() -> void:
	_ui.visible = false
	_level_select.open()


func _return() -> void:
	_show_world()
	_ui.visible = true
	_menu.reopen()


func _play_level(path: String) -> void:
	await _leave_level_select(path)
	GameManager.start_single_level(path)


func _continue_run(run: SavedRun) -> void:
	await _leave_level_select(run.scene)
	GameManager.continue_run(run)


func _leave_level_select(scene: String) -> void:
	_menu.lock()
	_level_select.visible = false
	await _vignette.world.leave(scene)


func _show_leaderboard() -> void:
	var board: MenuPage = leaderboard_scene.instantiate()
	_layer.add_child(board)
	board.back_pressed.connect(board.queue_free)
	board.back_pressed.connect(_return)
	_ui.visible = false
	board.open()
