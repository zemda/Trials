extends MouthLook

## a mouth at the end of a stomach that hangs from the roof. It is drawn as the picture has it: down is out of the mouth

const STANDS := Color(0.91, 0.83, 0.78)
const FRAMES := 4
## px of a frame of the ring of lips that lie past the mouth
const RIM := 12.0
## px its last teeth stand out past what they reach
const OVER := 7.0

## frames from gaping to shut, the far half of the lips with the hole over the near half
@export var ring: Texture2D
@export var trunk: Texture2D

@onready var _sack: Node2D = $Sack
@onready var _veil: Node2D = $Veil
@onready var _chew: MouthChew = $"../Chew"


func _ready() -> void:
	scale = Vector2(signf(_mouth.global_transform.x.x), -1.0)


func pose(shut: float, shake: float) -> void:
	super(shut, shake)
	var has_him := _chew.is_busy()
	var gulp := shut if has_him else 0.0
	_veil.visible = has_him
	_sack.scale = Vector2(1.0 + 0.12 * gulp, 1.0 - 0.05 * gulp)
	_veil.scale = _sack.scale


func _draw() -> void:
	var half := _mouth.wide * Mouth.CELL * 0.5
	var out := _mouth.reach * Mouth.CELL * (1.0 - _shut)
	_lips(0)
	if out > 1.0:
		var size := Vector2(trunk.get_width(), minf(out + OVER, trunk.get_height()))
		draw_texture_rect_region(trunk, Rect2(Vector2(-size.x / 2.0 + _shake, -Mouth.LIP / 2.0), size + Vector2(0.0, Mouth.LIP / 2.0)), Rect2(Vector2(0.0, trunk.get_height() - size.y), size))
	_lips(1)
	if _shut >= 1.0:
		draw_rect(Rect2(-half, -2.0, half * 2.0, 2.0), STANDS)


func _lips(row: int) -> void:
	var size := ring.get_size() / Vector2(FRAMES, 2.0)
	var frame := roundi(_shut * (FRAMES - 1))
	draw_texture_rect_region(ring, Rect2(Vector2(-size.x / 2.0 - _shake, RIM - size.y), size), Rect2(Vector2(frame, row) * size, size))
