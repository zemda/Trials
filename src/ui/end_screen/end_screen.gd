class_name EndScreen
extends Node

const WORLD_WINDOW := preload("res://ui/world_window/WorldWindow.tscn")

@export var leaderboard_scene: PackedScene

@onready var _vignette: Vignette = $Vignette
@onready var _staging: AnimationPlayer = %Staging
@onready var _subtitle: Label = %Subtitle
@onready var _summary: RunSummary = %Summary
@onready var _rows_scroll: ScrollContainer = %RowsScroll
@onready var _menu: EndMenu = %Menu
@onready var _level_select: Control = %LevelSelect
@onready var _rick_roll: RickRoll = %RickRoll
@onready var _ui: Control = %UI

var _session: RunSession
var _world: WorldWindow


func _ready() -> void:
	_session = GameManager.session
	_subtitle.text = _subtitle_text()
	_summary.show_session(_session, GameManager.total_time())
	_menu.reward = _vignette.chest
	_rows_scroll.focus_neighbor_bottom = _rows_scroll.get_path_to(_vignette.chest)
	_vignette.chest.focus_neighbor_top = _vignette.chest.get_path_to(_rows_scroll)
	_menu.play_again_pressed.connect(GameManager.restart_game)
	_menu.main_menu_pressed.connect(GameManager.go_to_main_menu)
	_menu.level_select_pressed.connect(_open_level_select)
	_menu.leaderboard_pressed.connect(_show_leaderboard)
	_level_select.back_pressed.connect(_close_level_select)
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
	return "you made it out"


func _on_staging_finished(animation: StringName) -> void:
	if animation == &"reveal":
		_menu.arm(_session.ranks_run_time() and not RunEnv.is_offline())
	else:
		_menu.reopen()


func _on_reward_opened() -> void:
	_menu.hold()
	_staging.play(&"twist")
	_rick_roll.launch()


func _open_level_select() -> void:
	# the one who walks through the list takes his place
	GameManager.delete_player()
	_world = WORLD_WINDOW.instantiate()
	_ui.add_child(_world)
	_ui.move_child(_world, _level_select.get_index())
	_level_select.level_focused.connect(_world.visit)
	_level_select.open()


func _close_level_select() -> void:
	_world.queue_free()
	_level_select.visible = false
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
	await _world.leave(scene)


func _show_leaderboard() -> void:
	var board: Control = leaderboard_scene.instantiate()
	_ui.add_child(board)
	board.visible = true
	board.back_pressed.connect(_close_leaderboard.bind(board))
	board.initialize()


func _close_leaderboard(board: Control) -> void:
	board.queue_free()
	_menu.reopen()
