class_name EchoOverlay
extends Node2D

const MARKER := preload("res://assets/sprites/enemy/echo/echo_marker.svg")
const THREAD_TEXTURE := preload("res://assets/sprites/enemy/echo/echo_thread.svg")
const THREAD_STEP := 3
const THREAD_HEIGHT := -13.0
const MARKER_INSET := 28.0

var _echoes: Array[Echo]
var _thread := Line2D.new()
var _markers := Node2D.new()


func _init(echoes: Array[Echo]) -> void:
	_echoes = echoes
	name = "Overlay"


func _ready() -> void:
	_thread.name = "Thread"
	_thread.texture = THREAD_TEXTURE
	_thread.texture_mode = Line2D.LINE_TEXTURE_TILE
	_thread.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_thread.width = 2.0
	_thread.z_index = -1
	add_child(_thread)
	_markers.name = "Markers"
	_markers.z_index = 50
	_markers.draw.connect(_draw_markers)
	add_child(_markers)
	set_process(false)


func _process(_delta: float) -> void:
	_markers.queue_redraw()
	if _echoes.is_empty():
		set_process(false)


func show_markers() -> void:
	set_process(true)


func thread_points() -> PackedVector2Array:
	return _thread.points


func clear() -> void:
	_thread.points = PackedVector2Array()


func update_thread(tape: EchoTape, clock: int) -> void:
	if _echoes.is_empty():
		if _thread.points.size() > 0:
			clear()
		return
	var from := clock
	var to := tape.last_tick
	for echo in _echoes:
		if echo.state != Echo.State.HIDDEN:
			from = mini(from, echo.tick)
	from = maxi(from, tape.oldest())
	var points := PackedVector2Array()
	var t := from
	while t <= to:
		if tape.has(t):
			points.append(tape.position_at(t) + Vector2(0.0, THREAD_HEIGHT))
		t += THREAD_STEP
	if to >= from and (to - from) % THREAD_STEP != 0 and tape.has(to):
		points.append(tape.position_at(to) + Vector2(0.0, THREAD_HEIGHT))
	_thread.points = points


func _draw_markers() -> void:
	if _echoes.is_empty():
		return
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var inner := view.grow(-MARKER_INSET)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	for echo in _echoes:
		if echo.state == Echo.State.HIDDEN or echo.state == Echo.State.GONE:
			continue
		var target := echo.global_position + Vector2(0.0, THREAD_HEIGHT)
		if view.has_point(target):
			continue
		var at := target.clamp(inner.position, inner.end)
		var scale_back := 1.0 / get_viewport().get_canvas_transform().get_scale().x
		_markers.draw_set_transform(at, (target - at).angle(), Vector2.ONE * scale_back * 2.0)
		_markers.draw_texture(MARKER, -MARKER.get_size() / 2.0)
	_markers.draw_set_transform(Vector2.ZERO)
