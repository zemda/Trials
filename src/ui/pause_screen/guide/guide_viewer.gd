class_name GuideViewer
extends CanvasLayer

const CAMERA_SMOOTHING := 6.0
const MARGIN := 32

var _playback: GuidePlayback
var _player_camera: Camera2D
var _camera := Camera2D.new()
var _level: LevelManager


func watch(leg: GuideLeg, level: LevelManager, player: Player) -> void:
	set_process_input(false)
	_player_camera = player.get_node("Camera2D")
	_level = level
	_playback = GuidePlayback.new()
	_playback.process_mode = Node.PROCESS_MODE_ALWAYS
	level.add_child(_playback)
	_playback.play(leg, player, level)
	_playback.finished.connect(_close)
	_camera.limit_enabled = _player_camera.limit_enabled
	# not the player camera's, a held view would let the figure run out of the picture
	_camera.limit_left = int(level.camera_limit_left)
	_camera.limit_right = int(level.camera_limit_right)
	_hold_figure()
	_camera.zoom = _player_camera.zoom
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = CAMERA_SMOOTHING
	_playback.figure().add_child(_camera)
	_camera.make_current()
	_camera.reset_smoothing()
	# the click that opened the guide must not close it
	await get_tree().process_frame
	set_process_input(true)


func _process(_delta: float) -> void:
	if not get_tree().paused:
		_close()
	elif not is_queued_for_deletion():
		_hold_figure()


# a room's own view goes past the level's top and bottom, he has to be seen there too
func _hold_figure() -> void:
	var y := int(_playback.figure().global_position.y)
	var top := int(_level.camera_limit_top)
	var bottom := int(_level.camera_limit_bottom)
	_camera.limit_top = top - _past(top - y)
	_camera.limit_bottom = bottom + _past(y - bottom)


# nothing while he is well inside, clear of the lines of text once he is out
func _past(out: int) -> int:
	var near := maxi(out + MARGIN, 0)
	return near + mini(near, MARGIN)


func _input(event: InputEvent) -> void:
	var button := event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	if button and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_close()


func _exit_tree() -> void:
	if is_instance_valid(_player_camera):
		_player_camera.make_current()
	if is_instance_valid(_playback):
		_playback.queue_free()


func _close() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_player_camera):
		_player_camera.make_current()
	if is_instance_valid(_playback):
		_playback.queue_free()
	queue_free()
	GameManager.resume_game()
