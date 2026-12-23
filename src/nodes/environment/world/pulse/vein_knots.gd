class_name VeinKnots
extends Node2D
## the beads of a vein: what is written burns in them, the oldest weakest

const FRAME := Vector2(32.0, 32.0)
const BURNS: Array[float] = [0.4, 0.7, 1.0]
const HOT := 4
## knots before a written one at which it starts to swell
const WARNS := 3
const HALO := 0.42
const SWELLS := 0.16

## five states side by side from dark to about to beat, thin ones above thick ones
@export var sheet: Texture2D
@export var halo: Texture2D

@onready var _vein := Vein.of(self)
@onready var _way: VeinWay = get_parent()
@onready var _glow: Node2D = $Glow


func _ready() -> void:
	_glow.draw.connect(_draw_glow)


func refresh() -> void:
	queue_redraw()
	_glow.queue_redraw()


func _burns(knot: int) -> int:
	var rank := _vein.rank(knot)
	return -1 if rank < 0 else clampi(BURNS.size() - _vein.written.size() + rank, 0, BURNS.size() - 1)


## 0 while its beat is far, 1 when it comes
func _near(knot: int) -> float:
	var away := _vein.ticks_to(knot) / (_vein.knot_time * Engine.physics_ticks_per_second)
	return clampf(1.0 - away / (WARNS + 1.0), 0.0, 1.0)


func _draw() -> void:
	for knot in _vein.knots:
		if not _way.carries(knot):
			continue
		var state := _burns(knot) + 1
		if state > 0 and _near(knot) > 0.5:
			state = HOT
		var from := Vector2(state, float(_way.is_thick(knot))) * FRAME
		draw_texture_rect_region(sheet, Rect2((_way.place(knot) - FRAME * 0.5).round(), FRAME), Rect2(from, FRAME))


func _draw_glow() -> void:
	var size := halo.get_size()
	for knot in _vein.written:
		if not _way.carries(knot):
			continue
		var near := _near(knot)
		var wide := size * (HALO + SWELLS * near) * (1.0 if _way.is_thick(knot) else 0.75)
		_glow.draw_texture_rect(halo, Rect2(_way.place(knot) - wide * 0.5, wide), false, Color(1.0, 1.0, 1.0, BURNS[_burns(knot)] * lerpf(0.55, 1.0, near)))
