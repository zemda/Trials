class_name WarpField
extends PhaseBlock

const GROW := 0.8
const FADE := 0.3
const BACK := Vector2(0.0, 4.0)
const PLAIN := preload("res://nodes/environment/world/loom/warp_skin.tres")
const PICTURE := preload("res://assets/sprites/loom/warp_field.svg")
const PICTURE_WIDTH := 96.0
const CORD := Rect2(104.0, 0.0, 2.0, 64.0)
const COMB := 4.0
const SWING := 13.0
const CALM := 6.0

var clock: WarpClock

var _shown := -1

@onready var _slack: WarpSlack = $Slack


func _ready() -> void:
	binding_script = WarpClock
	super()
	_art.hide()
	var skin: Array[Texture2D] = []
	skin.resize(Look.size())
	skin.fill(PLAIN)
	set_skin(skin)
	_slack.position = BACK - Vector2(0.0, cells.y * TILE / 2.0)
	_slack.hang(int(cells.x * TILE - 2.0 * COMB))
	var seen := VisibleOnScreenNotifier2D.new()
	seen.rect = Rect2(-Vector2(cells) * TILE / 2.0, Vector2(cells) * TILE + BACK)
	seen.screen_entered.connect(set_process.bind(true))
	seen.screen_exited.connect(set_process.bind(false))
	add_child(seen)
	set_process(false)


func burst() -> void:
	pass


func _process(_delta: float) -> void:
	var rows := _white_rows()
	var shown := rows * 4 + _state
	if shown != _shown:
		_shown = shown
		_slack.visible = _state == State.GHOST
		queue_redraw()
	if _slack.visible:
		_slack.scale.y = _slackness() * (1.0 - rows / (cells.y * TILE))


func _slackness() -> float:
	if clock == null or not clock.active:
		return 1.0
	var since := clock.beat - clock.seconds_to_clack()
	return 1.0 - exp(-since * CALM) * cos(since * SWING)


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
	var corner := -size / 2.0 if is_solid() else BACK - size / 2.0
	for x: float in [1.0, size.x - 3.0]:
		draw_texture_rect_region(PICTURE, Rect2(corner + Vector2(x, -CORD.size.y), CORD.size), CORD)
	var dark := size.y - _white_rows()
	_draw_comb(corner, 0.0, size.y, not is_solid())
	if is_solid() or is_waiting():
		_draw_cords(corner, 0.0, dark, true)
	_draw_cords(corner, dark, size.y, false)


func _draw_comb(corner: Vector2, top: float, bottom: float, worn: bool) -> void:
	var y := top + (TILE if worn else 0.0)
	var size := Vector2(COMB, bottom - top)
	draw_texture_rect_region(PICTURE, Rect2(corner + Vector2(0.0, top), size), Rect2(Vector2(0.0, y), size))
	draw_texture_rect_region(PICTURE, Rect2(corner + Vector2(cells.x * TILE - COMB, top), size), Rect2(Vector2(PICTURE_WIDTH - COMB, y), size))


func _draw_cords(corner: Vector2, top: float, bottom: float, worn: bool) -> void:
	if bottom <= top:
		return
	var size := Vector2(cells.x * TILE - 2.0 * COMB, bottom - top)
	var from := Vector2(COMB, top + (TILE if worn else 0.0))
	draw_texture_rect_region(PICTURE, Rect2(corner + Vector2(COMB, top), size), Rect2(from, size))
