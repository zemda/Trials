class_name WaterRing
extends RefCounted

const CORNERS := 48
const NEAREST := -240.0
const SIDES := 0.12
const BROKEN := 0.65

static var _line := PackedVector2Array()
static var _light := PackedColorArray()


# place is x along the row and px behind the play plane
static func draw(canvas: CanvasItem, center: Vector2, water: float, place: Vector2, radius: float, color: Color, base := 1.0, width := 1.0, broken := BROKEN) -> void:
	_line.resize(CORNERS + 1)
	_light.resize(CORNERS + 1)
	for i in CORNERS + 1:
		var turn := TAU * i / CORNERS
		var z := maxf(place.y + sin(turn) * radius, NEAREST + HouseRows.eye())
		var size := HousePainter.size_at(z) / base
		_line[i] = center + Vector2(place.x + cos(turn) * radius - center.x, water - center.y) * size
		var ripple := sin(turn * 5.0 + place.x + radius * 0.021) * sin(turn * 11.0 + place.y - radius * 0.034)
		_light[i] = Color(color, color.a * lerpf(SIDES, 1.0, absf(sin(turn))) * maxf(1.0 - broken * (0.5 + 0.5 * ripple), 0.0))
	canvas.draw_polyline_colors(_line, _light, width)
