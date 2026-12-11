extends Node2D
## Draws what is not the creature itself: the aim line, the charge sparks and the
## afterimages of a dash.

const WispSprites := preload("res://nodes/enemy/wisp/wisp_sprites.gd")

const TRAIL_LIFE := 0.22
const MAX_TRAIL := 12

var _wisp: Wisp
var _trail: Array[Dictionary] = []
var _trail_timer := 0.0


func _ready() -> void:
	_wisp = get_parent() as Wisp
	z_index = -1


## Called every physics tick of the dash. A fixed spacing in time keeps the trail
## the same at any frame rate.
func add_trail(delta: float) -> void:
	_trail_timer += delta
	if _trail_timer < 0.02:
		return
	_trail_timer = 0.0
	_trail.append({"position": _wisp.global_position, "age": 0.0, "flip": _wisp.sprite.flip_h})
	if _trail.size() > MAX_TRAIL:
		_trail.pop_front()


func _physics_process(delta: float) -> void:
	for ghost in _trail:
		ghost.age += delta
	while not _trail.is_empty() and _trail[0].age > TRAIL_LIFE:
		_trail.pop_front()
	queue_redraw()


func _draw() -> void:
	var texture := WispSprites.texture(2)
	for ghost in _trail:
		var fade: float = 1.0 - ghost.age / TRAIL_LIFE
		var at: Vector2 = to_local(ghost.position).round()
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

