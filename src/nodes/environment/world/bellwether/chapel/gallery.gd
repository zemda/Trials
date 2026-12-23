class_name ChapelGallery
extends StaticBody2D

signal broke

const THICK := 12.0
# over the deck, a rail stands on it
const RAIL := 26.0
const WHOLE := preload("res://assets/sprites/world/chapel/gallery.svg")
const PULPIT := preload("res://assets/sprites/world/chapel/pulpit.svg")
const CHAIN := preload("res://assets/sprites/world/chapel/chain.svg")
const WHOLE_CHAINS: Array[float] = [-72.0, -18.0, 72.0, 152.0]
const PULPIT_CHAINS: Array[float] = [-17.0, 17.0]
# x in the picture of the whole, from and to
const PIECES: Array[Vector2] = [Vector2(0.0, 59.0), Vector2(101.0, 165.0), Vector2(165.0, 240.0)]
const PIECES_FALL := 0.8
const HANGS := 103.0

@export var whole := Vector2(-80.0, 160.0)
@export var pulpit := Vector2(-21.0, 21.0)

# its ends, zero when there is nothing left
var span := Vector2.ZERO:
	set(value):
		if span == whole and value == pulpit:
			_broke = 0.0
			broke.emit()
		span = value
		_fit.call_deferred()

var _broke := INF

@onready var _shape: CollisionShape2D = $Shape


func _physics_process(delta: float) -> void:
	if _broke < PIECES_FALL:
		_broke += delta
		queue_redraw()


func reset() -> void:
	_broke = INF


func _fit() -> void:
	_shape.disabled = span == Vector2.ZERO
	(_shape.shape as RectangleShape2D).size = Vector2(maxf(span.y - span.x, 1.0), THICK)
	_shape.position = Vector2((span.x + span.y) * 0.5, THICK * 0.5)
	queue_redraw()


func _draw() -> void:
	if _broke < PIECES_FALL:
		_draw_pieces(490.0 * _broke * _broke)
	draw_set_transform(Vector2.ZERO)
	if span == Vector2.ZERO:
		return
	var is_whole := span == whole
	for x: float in WHOLE_CHAINS if is_whole else PULPIT_CHAINS:
		draw_chain(self, Vector2(x, 4.0), HANGS)
	draw_texture(WHOLE if is_whole else PULPIT, Vector2(span.x, -RAIL if is_whole else 0.0))


# up from its foot, the canvas has to repeat
static func draw_chain(canvas: CanvasItem, foot: Vector2, tall: float) -> void:
	var wide := CHAIN.get_width()
	canvas.draw_texture_rect(CHAIN, Rect2(foot.x - wide * 0.5, foot.y - tall, wide, tall), true)


func _draw_pieces(low: float) -> void:
	for i in PIECES.size():
		var part := PIECES[i]
		var size := Vector2(part.y - part.x, WHOLE.get_height())
		draw_set_transform(Vector2(whole.x + (part.x + part.y) * 0.5, size.y * 0.5 - RAIL + low), (i - 0.7) * 1.6 * _broke)
		draw_texture_rect_region(WHOLE, Rect2(size * -0.5, size), Rect2(Vector2(part.x, 0.0), size))
