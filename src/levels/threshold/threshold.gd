class_name Threshold
extends Node2D
## between two acts: the light goes out around the player and he goes on in the next one as he came
## with a way out he goes on elsewhere in the same act

signal area_level_completed

const TILE := 16.0
## nobody comes out faster than an eye can follow (px/s)
const FASTEST := 480.0

## in tiles
@export var size := Vector2i(4, 2)
## from here to where he comes out, in tiles, none leads into the next act
@export var way_out := Vector2.ZERO
## turns his movement on the way, in degrees
@export var turn := 0.0
## px/s he comes out with at most
@export var fastest := FASTEST

var _opening: Rect2
# the one of a run that starts over is gone before its level is
var _player: Player:
	get:
		return GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelDoneArea.GROUP)
	var extent := Vector2(size) * TILE
	_opening = Rect2(global_position - extent / 2.0, extent)


func _physics_process(_delta: float) -> void:
	if _opening.has_point(_player.global_position) and not _player.is_dead and not LoadingScreen.is_shown():
		take()


## takes him from wherever he is
func take() -> void:
	_player.hook.let_go()
	_player.untouchable = true
	var movement := _player.velocity.limit_length(fastest).rotated(deg_to_rad(turn))
	var dark := await _go_dark()
	if GameManager.is_loading():
		return
	_player.carry(movement)
	if way_out != Vector2.ZERO:
		_player.teleport(global_position + way_out * TILE)
		_player.camera.cut()
		_player.launch(movement)
		LoadingScreen.hide_loading_screen()
		return
	if SceneChanger.is_loading_ahead():
		await _fall_on(dark)
		if GameManager.is_loading():
			return
	# this node goes with its act, he does not
	GameManager.level_loaded.connect(_player.camera.cut, CONNECT_ONE_SHOT)
	GameManager.level_loaded.connect(_player.launch.bind(movement), CONNECT_ONE_SHOT)
	area_level_completed.emit()


func _go_dark() -> Dark:
	return await LoadingScreen.go_dark()


## the next act is still on its way, he is alone in the dark until it is there
func _fall_on(dark: Dark) -> void:
	LevelManager.of(self).hide()
	_player.camera.limit_enabled = false
	await dark.linger(SceneChanger.is_loading_ahead)
	_player.camera.limit_enabled = true
