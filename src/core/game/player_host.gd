class_name PlayerHost
extends Node

const OFFSTAGE := Vector2(-2000, 0)

var _player: Player
var _controls_on := false


## makes a player when there is none, a level's nodes ask before the level itself is ready
func get_player() -> Player:
	if not has_player():
		_spawn()
	return _player


func has_player() -> bool:
	return is_instance_valid(_player) and not _player.is_queued_for_deletion()


func discard() -> void:
	if has_player():
		_player.queue_free()
	_player = null
	_controls_on = false


## a new one, there before the next scene looks for him
func renew() -> void:
	if has_player():
		for group in _player.get_groups():
			_player.remove_from_group(group)
	discard()
	_spawn()


func controls_enabled() -> bool:
	return _controls_on


func enable_controls() -> void:
	if _controls_on or not has_player():
		return
	_controls_on = true
	_player.visible = true
	_apply_controls.call_deferred()


func disable_controls() -> void:
	if not _controls_on or not has_player():
		return
	_controls_on = false
	_player.velocity = Vector2.ZERO
	_player.visible = false
	_apply_controls.call_deferred()


func place(at: Vector2, shown: bool) -> void:
	var player := get_player()
	player.teleport(at)
	_move_body_now(player)
	player.visible = shown
	player.velocity = Vector2.ZERO
	player.is_dead = false


func park() -> void:
	if not has_player():
		return
	_player.visible = false
	_player.velocity = Vector2.ZERO
	_player.global_position = OFFSTAGE
	_player.set_physics_process(false)
	_player.set_process_input(false)
	if _controls_on:
		_controls_on = false
		_apply_controls.call_deferred()


# a kinematic body moved while switched off keeps its old place for a tick, areas there would see it
func _move_body_now(player: Player) -> void:
	var body := player.get_rid()
	PhysicsServer2D.body_set_mode(body, PhysicsServer2D.BODY_MODE_STATIC)
	PhysicsServer2D.body_set_state(body, PhysicsServer2D.BODY_STATE_TRANSFORM, player.global_transform)
	PhysicsServer2D.body_set_mode(body, PhysicsServer2D.BODY_MODE_KINEMATIC)


# zero smoothing, the camera's interpolation reset would otherwise carry it a tick past the player
func without_camera_smoothing(action: Callable) -> void:
	var camera: Camera2D = _player.get_node_or_null("Camera2D") if has_player() else null
	if camera == null:
		action.call()
		return
	var speed := camera.position_smoothing_speed
	camera.position_smoothing_speed = 0.0
	action.call()
	camera.position_smoothing_speed = speed


func _spawn() -> void:
	_player = SceneManager.get_player_instance()
	_player.visible = false
	_player.global_position = OFFSTAGE
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_controls_on = false
	get_tree().root.add_child.call_deferred(_player)


# deferred since a body callback may be mid physics flush, applies the last request
func _apply_controls() -> void:
	if not has_player():
		return
	if _controls_on:
		_player.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		without_camera_smoothing(func() -> void: _player.process_mode = Node.PROCESS_MODE_DISABLED)
	_player.set_physics_process(_controls_on)
	_player.set_process(_controls_on)
	_player.set_process_input(_controls_on)
