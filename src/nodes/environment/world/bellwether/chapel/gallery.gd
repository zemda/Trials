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
const WINGS_CHAINS: Array[float] = [-40.0, 40.0]
# x in the picture of the whole, from and to
const PIECES: Array[Vector2] = [Vector2(0.0, 35.0), Vector2(125.0, 170.0), Vector2(170.0, 240.0)]
const WINGS: Array[Vector2] = [Vector2(35.0, 59.0), Vector2(101.0, 125.0)]
const PIECES_FALL := 1.1
# px a second, up as the blow comes and away from the pulpit
const TOSSED := 150.0
const APART := 34.0
const HANGS := 103.0

@export var whole := Vector2(-80.0, 160.0)
## what the first blow leaves, the second one the pulpit
@export var wide := Vector2(-45.0, 45.0)
@export var pulpit := Vector2(-21.0, 21.0)

# its ends, zero when there is nothing left
var span := Vector2.ZERO:
	set(value):
		span = value
		_fit.call_deferred()

var _broke := INF
var _pieces: Array[Vector2] = []
# what carried him before the blow
var _held := Vector2.ZERO

@onready var _shape: CollisionShape2D = $Shape
@onready var _falling: Node2D = $Pieces


func _ready() -> void:
	_falling.draw.connect(_draw_pieces)


func _physics_process(delta: float) -> void:
	if _broke < PIECES_FALL:
		_broke += delta
		_falling.queue_redraw()


func reset() -> void:
	_broke = INF
	_falling.queue_redraw()


# both hands of one stroke are one blow
func smash() -> void:
	if _broke < PIECES_FALL or span == pulpit or span == Vector2.ZERO:
		return
	_pieces = PIECES if span == whole else WINGS
	_held = wide
	_broke = 0.0
	broke.emit()
	span = wide if span == whole else pulpit


# the hands stop at its edge, the second of a stroke at the same as the first
func shelters(body: Rect2) -> bool:
	var left := wide if span == whole else _held if _broke < PIECES_FALL else span
	var at := global_position
	return left != Vector2.ZERO and body.end.y < at.y + THICK and body.end.x > at.x + left.x and body.position.x < at.x + left.y


func _fit() -> void:
	_shape.disabled = span == Vector2.ZERO
	(_shape.shape as RectangleShape2D).size = Vector2(maxf(span.y - span.x, 1.0), THICK)
	_shape.position = Vector2((span.x + span.y) * 0.5, THICK * 0.5)
	queue_redraw()


func _draw() -> void:
	if span == Vector2.ZERO:
		return
	if span == whole:
		for x in WHOLE_CHAINS:
			draw_chain(self, Vector2(x, 4.0), HANGS)
		draw_texture(WHOLE, Vector2(whole.x, -RAIL))
		return
	for x in PULPIT_CHAINS:
		draw_chain(self, Vector2(x, 4.0), HANGS)
	if span == wide:
		for x in WINGS_CHAINS:
			draw_chain(self, Vector2(x, 4.0), HANGS)
		for part in WINGS:
			var size := Vector2(part.y - part.x, WHOLE.get_height())
			draw_texture_rect_region(WHOLE, Rect2(Vector2(whole.x + part.x, -RAIL), size), Rect2(Vector2(part.x, 0.0), size))
	draw_texture(PULPIT, Vector2(pulpit.x, 0.0))


# up from its foot, the canvas has to repeat
static func draw_chain(canvas: CanvasItem, foot: Vector2, tall: float) -> void:
	var wide_link := CHAIN.get_width()
	canvas.draw_texture_rect(CHAIN, Rect2(foot.x - wide_link * 0.5, foot.y - tall, wide_link, tall), true)


func _draw_pieces() -> void:
	if _broke >= PIECES_FALL:
		return
	var low := 490.0 * _broke * _broke - TOSSED * _broke
	for part in _pieces:
		var size := Vector2(part.y - part.x, WHOLE.get_height())
		var out := whole.x + (part.x + part.y) * 0.5
		var away := signf(out)
		_falling.draw_set_transform(Vector2(out + away * APART * _broke, size.y * 0.5 - RAIL + low), (away * 0.9 + out * 0.008) * _broke)
		_falling.draw_texture_rect_region(WHOLE, Rect2(size * -0.5, size), Rect2(Vector2(part.x, 0.0), size))
