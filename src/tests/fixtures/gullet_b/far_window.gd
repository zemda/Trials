extends Node2D
## grey stand-in for the lit window that walks past outside: the eye blinking stops it

const SPEED := 30.0
const WAITS := 3.0
const SPAN := 480.0

var _from := 0.0
var _waits := 0.0


func _ready() -> void:
	_from = position.x
	var eye := get_tree().get_first_node_in_group(BlinkingEye.GROUP) as BlinkingEye
	eye.blinked.connect(func() -> void: _waits = WAITS)


func _physics_process(delta: float) -> void:
	_waits -= delta
	if _waits <= 0.0:
		position.x = _from + fposmod(position.x - _from + SPEED * delta, SPAN)
	queue_redraw()


func _draw() -> void:
	var step := sin(position.x * 0.1) * 6.0 if _waits <= 0.0 else 0.0
	draw_line(Vector2(-6, 8), Vector2(-10 + step, 40), Color(0.1, 0.1, 0.1), 2.0)
	draw_line(Vector2(6, 8), Vector2(10 - step, 40), Color(0.1, 0.1, 0.1), 2.0)
	draw_rect(Rect2(-9, -8, 18, 16), Color(0.1, 0.1, 0.1))
	# turned towards him it looks square at him
	draw_rect(Rect2(-6, -5, 12, 10) if _waits > 0.0 else Rect2(0, -4, 6, 8), Color.WHITE)
