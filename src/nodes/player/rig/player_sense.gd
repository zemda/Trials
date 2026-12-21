class_name PlayerSense
extends RefCounted
## Reads a live Player, its hook and the rope it holds into a MotionInput, once per physics tick after they moved.


const ABILITIES: Array[StringName] = [&"DASH", &"GLIDE", &"SLAM_WINDUP", &"SLAM", &"SLAM_LAND"]
const PUSH_FROM_HAZARD := 140.0
const PUSH_KEEP := 0.5

## Returns where the player aims, in world space; the mouse unless a script steers it.
var aim: Callable

var _player: Player
var _hook: Node2D
var _hook_aim: Node
var _hazards: Area2D
var _last := Vector2.ZERO
var _last_velocity := Vector2.ZERO
var _fresh := true
var _death_push := Vector2.ZERO
var _died := false


func _init(player: Player) -> void:
	_player = player
	_hook = player.get_node("GrapplingHook")
	_hook_aim = _hook.get_node("Aim")
	_hazards = player.get_node("HazardDetector")
	aim = player.get_global_mouse_position
	player.player_death.connect(_on_death)


func restart() -> void:
	_fresh = true
	_died = false


func read(into: MotionInput, delta: float) -> void:
	var at := _player.global_position
	var velocity := Vector2.ZERO if _fresh else (at - _last) / delta
	into.tick += 1
	into.acceleration = Vector2.ZERO if _fresh else (velocity - _last_velocity) / delta
	into.position = at
	into.velocity = velocity
	_last = at
	_last_velocity = velocity
	_fresh = false
	into.flying = not _player.is_physics_processing()
	into.on_floor = _player.is_on_floor() and not into.flying
	into.wall = -signf(_player.get_wall_normal().x) if _player.is_on_wall_only() and not into.flying else 0.0
	into.steer = Input.get_axis("move_left", "move_right")
	into.aim = aim.call()
	into.dead = _died
	into.death_push = _death_push
	var state := _player.fsm.current_state.state_name
	into.ability = state if state in ABILITIES else &""
	_read_rope(into)
	_read_hook(into)


func _read_rope(into: MotionInput) -> void:
	into.on_rope = _player.is_attached_to_rope
	if not into.on_rope:
		return
	into.rope_grip = Rope.hands_of(_player)
	for node in _player.get_tree().get_nodes_in_group(Rope.GROUP):
		var rope := node as Rope
		if rope != null and rope.is_held():
			into.rope_up = up_along_rope(rope, into.rope_grip)
			return


static func up_along_rope(rope: Rope, grip: Vector2) -> Vector2:
	var corners := rope.bend_points()
	if not corners.is_empty():
		return (corners[corners.size() - 1] - grip).normalized()
	var points := rope.point_positions()
	var link := clampi(floori(rope.held_length() / rope.segment_spacing), 0, points.size() - 1)
	for k in range(link, -1, -1):
		if points[k].distance_to(grip) > 3.0:
			return (points[k] - grip).normalized()
	return (rope.global_position - grip).normalized()


func _read_hook(into: MotionInput) -> void:
	into.hook_from = _hook.global_position
	into.hauling = _hook.is_pulling()
	if _hook.is_hooked():
		var line: PackedVector2Array = _hook.get_rope_points()
		into.hook = MotionInput.Hook.ATTACHED
		into.hook_to = line[1] if line.size() >= 2 else into.hook_from + Vector2.UP
	elif _hook_aim.is_flying():
		into.hook = MotionInput.Hook.FLYING
		into.hook_to = _hook.get_anchor().global_position
	else:
		into.hook = MotionInput.Hook.NONE


func _on_death() -> void:
	_died = true
	var away := Vector2.UP
	var nearest := INF
	for area in _hazards.get_overlapping_areas():
		var offset := _player.global_position + Vector2(0.0, -13.0) - area.global_position
		if offset.length() < nearest:
			nearest = offset.length()
			away = offset.normalized() if offset != Vector2.ZERO else Vector2.UP
	_death_push = _last_velocity * PUSH_KEEP + away * PUSH_FROM_HAZARD
