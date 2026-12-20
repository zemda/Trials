class_name FlyMode
extends Node

const REASON := "fly mode"
const SPEED := 220.0
const FAST_SPEED := 700.0
const SEARCH_STEP := 4.0
const SEARCH_RADIUS := 200.0

var _player: Player
var _layer := 0
var _mask := 0
var _tag: CanvasLayer


func is_flying() -> bool:
	return _player != null


func toggle() -> void:
	if is_flying():
		_stop()
	else:
		_start()


func _start() -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	GameManager.session.mark_unranked(REASON)
	_player = player
	_layer = player.collision_layer
	_mask = player.collision_mask
	player.collision_layer = 0
	player.collision_mask = 0
	player.set_untouchable(true)
	player.fsm.change_state_to_default()
	player.fsm.process_mode = Node.PROCESS_MODE_DISABLED
	player.set_physics_process(false)
	_tag = _make_tag()
	add_child(_tag)


func _stop() -> void:
	if is_instance_valid(_player):
		_player.collision_layer = _layer
		_player.collision_mask = _mask
		_player.teleport(_free_spot(_player))
		_player.set_untouchable(false)
		_player.fsm.process_mode = Node.PROCESS_MODE_INHERIT
		_player.fsm.change_state_to_default()
		_player.set_physics_process(true)
	_player = null
	_tag.queue_free()


func _free_spot(player: Player) -> Vector2:
	var origin := player.global_position
	var transform := player.global_transform
	for ring in range(0, int(SEARCH_RADIUS / SEARCH_STEP) + 1):
		var radius := ring * SEARCH_STEP
		var samples := maxi(1, ring * 6)
		for i in samples:
			var spot := origin + Vector2.from_angle(TAU * i / samples) * radius
			transform.origin = spot
			if not player.test_move(transform, Vector2.ZERO, null, 0.0):
				return spot
	return origin


func _physics_process(delta: float) -> void:
	if not is_flying():
		return
	if not is_instance_valid(_player) or _player.is_dead:
		_player = null
		_tag.queue_free()
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := FAST_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else SPEED
	_player.global_position += direction * speed * delta


func _make_tag() -> CanvasLayer:
	var layer := CanvasLayer.new()
	var label := Label.new()
	label.text = "FLY"
	label.position = Vector2(8, 8)
	layer.add_child(label)
	return layer
