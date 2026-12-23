class_name GuideViewer
extends CanvasLayer

const CAMERA_SMOOTHING := 6.0

var _playback: GuidePlayback
var _player_camera: Camera2D


func watch(leg: GuideLeg, level: LevelManager, player: Player) -> void:
	set_process_input(false)
	_player_camera = player.get_node("Camera2D")
	_playback = GuidePlayback.new()
	_playback.process_mode = Node.PROCESS_MODE_ALWAYS
	level.add_child(_playback)
	_playback.play(leg, player, level)
	_playback.finished.connect(_close)
	var camera := Camera2D.new()
	camera.limit_enabled = _player_camera.limit_enabled
	# not the player camera's, a held view would let the figure run out of the picture
	camera.limit_left = int(level.camera_limit_left)
	camera.limit_right = int(level.camera_limit_right)
	camera.limit_top = int(level.camera_limit_top)
	camera.limit_bottom = int(level.camera_limit_bottom)
	camera.zoom = _player_camera.zoom
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = CAMERA_SMOOTHING
	_playback.figure().add_child(camera)
	camera.make_current()
	camera.reset_smoothing()
	# the click that opened the guide must not close it
	await get_tree().process_frame
	set_process_input(true)


func _process(_delta: float) -> void:
	if not get_tree().paused:
		_close()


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
