class_name WarpField
extends PhaseBlock
## one field of warp: floor on every other clack, else it hangs a plane back

## seconds the coming half grows white before the clack
const GROW := 0.8
## seconds the going half loses its white before it drops
const FADE := 0.3
const FILL := Color(0.72, 0.72, 0.72)
const WORN := Color(0.42, 0.42, 0.42)
## dark rim so floor reads on a light ground too
const RIM := Color(0.1, 0.1, 0.1)
const HUNG := Color(0.5, 0.5, 0.5)
## how far back the hanging half looks
const BACK := Vector2(0.0, 4.0)
## flat for a recording, which shows a field only while it is floor
const PLAIN := preload("res://nodes/environment/world/loom/warp_skin.tres")

var clock: WarpClock

var _shown := -1


func _ready() -> void:
	binding_script = WarpClock
	super()
	_art.hide()
	var skin: Array[Texture2D] = []
	skin.resize(Look.size())
	skin.fill(PLAIN)
	set_skin(skin)
	var seen := VisibleOnScreenNotifier2D.new()
	seen.rect = Rect2(-Vector2(cells) * TILE / 2.0, Vector2(cells) * TILE + BACK)
	seen.screen_entered.connect(set_process.bind(true))
	seen.screen_exited.connect(set_process.bind(false))
	add_child(seen)
	set_process(false)


func burst() -> void:
	pass


func _process(_delta: float) -> void:
	var shown := _white_rows() * 4 + _state
	if shown != _shown:
		_shown = shown
		queue_redraw()


## rows of white from the floor of the field up
func _white_rows() -> int:
	var height := cells.y * int(TILE)
	if clock == null:
		return height if is_solid() else 0
	var left := clock.seconds_to_clack() if clock.active else INF
	if is_solid():
		return ceili(height * minf(left / FADE, 1.0))
	return floori(height * clampf(1.0 - left / GROW, 0.0, 1.0))


func _draw() -> void:
	var size := Vector2(cells) * TILE
	var box := Rect2(-size / 2.0, size)
	var rows := _white_rows()
	if is_solid():
		draw_rect(box, WORN)
	else:
		box.position += BACK
		box = box.grow_individual(-2.0, 0.0, -2.0, 0.0)
	if rows > 0:
		draw_rect(Rect2(box.position.x, box.end.y - rows, box.size.x, rows), FILL)
	if is_solid() or is_waiting():
		draw_rect(box.grow(-0.5), RIM, false, 1.0)
		return
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], HUNG, 1.0, 4.0)
