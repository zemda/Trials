class_name ChapelBrush
extends HousePainter

const ART := "res://assets/sprites/world/chapel/"
const SILL := preload(ART + "sill.svg")
const STUMP := preload(ART + "stump.svg")
const BOARDS := preload(ART + "boards.svg")
const POOL := preload(ART + "pool.svg")
# from her back wall and the play height of the roofs, y down
const BED_Y := 248.0
const PIVOT := Vector2(288.0, -144.0)
const DEEP := 208.0
const RIDGE := -520.0
const FLOOR := -144.0
const BELLY := -128.0
const WATER := -150.0
const POOL_ENDS := Vector2(48.0, 390.0)
const FRONT_WALL := 560.0
const SILL_AT := Vector2(-16.0, -176.0)
# what the bell tears out of the sill
const HOLE := Vector2(256.0, 320.0)
const SPLASH := 150.0
const SPLASH_LIFE := 2.4

var pose: ChapelPose

var _line := PackedVector2Array()
var _slabs := DeepSheet.new(Vector2(0.0, DEEP / 48.0), Vector2(6.0, 0.0))


func begin(canvas: CanvasItem, shown: ChapelPose, center: Vector2) -> void:
	_canvas = canvas
	_center = center
	_up = 1.0
	pose = shown


func end() -> void:
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


# hers to the world: x, y over the water, z. her body leans about its middle
func _over(spot: Vector2, z: float) -> Vector3:
	var at := PIVOT + (spot - PIVOT).rotated(pose.lean)
	return Vector3(pose.at.x + at.x, BED_Y - at.y - pose.drop - pose.sink, z)


func _panel(art: Texture2D, corner: Vector2, z: float, tone := BODY, part := Rect2()) -> void:
	_canvas.draw_set_transform_matrix(Transform2D(pose.lean, Vector2.ONE * size_at(z), 0.0, _seen(_over(corner, z))))
	if part.has_area():
		_canvas.draw_texture_rect_region(art, Rect2(Vector2.ZERO, part.size), part, tone)
	else:
		_canvas.draw_texture(art, Vector2.ZERO, tone)


func _slab(art: Texture2D, from: float, to: float, y: float) -> void:
	_sheet(_slabs, art, Vector2(from, y), Vector2(to, y))


func _sheet(sheet: DeepSheet, art: Texture2D, foot: Vector2, head: Vector2) -> void:
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	sheet.draw(_canvas, art, _near(foot), _near(head), _center, DEEP, BODY)


func _near(spot: Vector2) -> Vector2:
	var at := _over(spot, 0.0)
	return Vector2(at.x, water - at.y)


func _waves(place: Vector2, since: float, reach: float) -> void:
	if since < 0.0 or since > SPLASH_LIFE:
		return
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	for late: float in [0.0, 0.16, 0.34]:
		var age := since / SPLASH_LIFE - late
		if age > 0.0:
			WaterRing.draw(_canvas, _center, water, place, lerpf(20.0, reach, sqrt(age)), Color(PLAIN, 0.5 * (1.0 - age) * (1.0 - age)))
