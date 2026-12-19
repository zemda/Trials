extends Node2D


const TRAIL_LIFE := 0.22
const MAX_TRAIL := 12

var _wisp: Wisp
var _trail: Array[Dictionary] = []
var _trail_timer := 0.0
var _origin_before_tick := Vector2.ZERO


func _ready() -> void:
	_wisp = get_parent() as Wisp
	z_index = -1


func _enter_tree() -> void:
	get_tree().physics_frame.connect(_remember_origin)


func _exit_tree() -> void:
	get_tree().physics_frame.disconnect(_remember_origin)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
		_remember_origin()


func _remember_origin() -> void:
	_origin_before_tick = global_position


func add_trail(delta: float) -> void:
	_trail_timer += delta
	if _trail_timer < 0.02:
		return
	_trail_timer = 0.0
	_trail.append({"position": _wisp.global_position, "age": 0.0, "flip": _wisp.sprite.flip_h})
	if _trail.size() > MAX_TRAIL:
		_trail.pop_front()


func _physics_process(delta: float) -> void:
	if _trail.is_empty():
		return
	for ghost in _trail:
		ghost.age += delta
	while not _trail.is_empty() and _trail[0].age > TRAIL_LIFE:
		_trail.pop_front()
	queue_redraw()


func _process(_delta: float) -> void:
	if not _trail.is_empty() and is_physics_interpolated_and_enabled():
		queue_redraw()


func _draw() -> void:
	var texture := Wisp.FRAMES[2]
	var shift := Vector2.ZERO
	if is_physics_interpolated_and_enabled():
		shift = global_position - _origin_before_tick.lerp(global_position, Engine.get_physics_interpolation_fraction())
	for ghost in _trail:
		var fade: float = 1.0 - ghost.age / TRAIL_LIFE
		var at: Vector2 = (to_local(ghost.position) + shift).round()
		var size := texture.get_size()
		var rect := Rect2(at - size * 0.5, size)
		if ghost.flip:
			rect = Rect2(rect.position + Vector2(size.x, 0.0), Vector2(-size.x, size.y))
		draw_texture_rect(texture, rect, false, Color(1.0, 1.0, 1.0, 0.45 * fade))

	if _wisp == null or _wisp.fsm.current_state == null:
		return
	if _wisp.fsm.current_state.state_name != &"AIM":
		return
	var end := to_local(_wisp.dash_end(_wisp.aim_direction))
	if _wisp.aim_locked:
		draw_line(Vector2.ZERO, end, Color(1.0, 1.0, 1.0, 0.95), 2.0)
		draw_circle(end, 2.0, Color.WHITE)
	else:
		draw_dashed_line(Vector2.ZERO, end, Color(1.0, 1.0, 1.0, 0.4), 1.0, 4.0)

