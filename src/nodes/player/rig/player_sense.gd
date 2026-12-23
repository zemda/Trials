class_name PlayerSense
extends RefCounted
## reads a live player, its hook and the rope it holds into a MotionInput, once per physics tick after they moved

const ABILITIES: Array[StringName] = [&"DASH", &"GLIDE", &"SLAM_WINDUP", &"SLAM", &"SLAM_LAND", &"HAULED"]
const PUSH_FROM_HAZARD := 140.0
const PUSH_KEEP := 0.5
## as much of a rope as hands get to, the rest is a straight line to where it hangs
const LINKS_NEAR := 7
## px from the end of what hauls him, from there on he only goes past it
const PAST := 24.0

## Returns where the player aims, in world space; the mouse unless a script steers it.
var aim: Callable

var _player: Player
var _hook: GrapplingHook
var _hook_aim: HookAim
var _ward: PlayerWard
var _hazards: Area2D
var _last := Vector2.ZERO
var _last_velocity := Vector2.ZERO
var _fresh := true
var _death_push := Vector2.ZERO
var _died := false
var _rope: Climbable
var _rope_held := 0.0
var _rope_line := PackedVector2Array()


func _init(player: Player) -> void:
	_player = player
	_hook = player.get_node("GrapplingHook")
	_hook_aim = _hook.get_node("Aim")
	_ward = player.ward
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
	var on_wall := _player.is_on_wall() if into.on_floor else _player.is_on_wall_only() and not into.flying
	into.wall = -signf(_player.get_wall_normal().x) if on_wall else 0.0
	into.steer = Input.get_axis(&"move_left", &"move_right")
	into.aim = aim.call()
	into.dead = _died
	into.death_push = _death_push
	var state := _player.fsm.current_state.state_name
	into.ability = state if state in ABILITIES else &""
	into.warding = _ward.is_up()
	_read_rope(into)
	_read_hook(into)


func _read_rope(into: MotionInput) -> void:
	into.on_rope = _player.is_attached_to_rope
	into.climbed = 0.0
	if not into.on_rope:
		_rope = null
		_read_haul(into)
		return
	into.tight = false
	if not is_instance_valid(_rope) or not _rope.is_held():
		_rope = held_rope(_player)
		if _rope == null:
			return
		_rope_held = _rope.held_length()
	into.rope_grip = Climbable.hands_of(_player)
	into.rope_up = up_along_rope(_rope, into.rope_grip)
	_trace_rope(into.rope_grip)
	into.line = _rope_line
	into.tight = _rope.is_tight()
	into.climbed = _rope_held - _rope.held_length()
	_rope_held = _rope.held_length()


## his hands stay where they are on it
func _read_haul(into: MotionInput) -> void:
	var hauler := Hauler.of(_player)
	var from := hauler.comes_from() if hauler != null else Vector2.INF
	var was_held := into.tight
	into.tight = from.is_finite()
	if not into.tight:
		return
	into.rope_grip = hauler.passes(Climbable.hands_of(_player))
	if not was_held or into.rope_grip.distance_to(from) > PAST:
		into.rope_up = (from - into.rope_grip).normalized()
	into.hold_straight(into.rope_grip, from)


func _trace_rope(grip: Vector2) -> void:
	var link := _rope.held_link()
	var near := mini(link + 1, LINKS_NEAR)
	_rope_line.resize(near + 2)
	# past its end the fists stay on that
	_rope_line[0] = grip if _rope.held_length() > 0.0 else _rope.point_at(0)
	for i in near:
		_rope_line[i + 1] = _rope.point_at(link - i)
	_rope_line[near + 1] = _rope.point_at(0)


static func held_rope(player: Player) -> Climbable:
	for node in player.get_tree().get_nodes_in_group(Climbable.GROUP):
		var rope := node as Climbable
		if rope != null and rope.is_held():
			return rope
	return null


static func up_along_rope(rope: Climbable, grip: Vector2, past := 3.0) -> Vector2:
	var corner := rope.corner_above()
	if corner != Vector2.INF:
		return (corner - grip).normalized()
	for link in range(rope.held_link(), -1, -1):
		var at := rope.point_at(link)
		if at.distance_to(grip) > past:
			return (at - grip).normalized()
	return (rope.global_position - grip).normalized()


func _read_hook(into: MotionInput) -> void:
	into.hook_from = _hook.global_position
	if _hook.is_hooked():
		var line := _hook.get_rope_points()
		into.hook = MotionInput.Hook.ATTACHED
		into.hook_to = line[1] if line.size() >= 2 else into.hook_from + Vector2.UP
		into.line = line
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
