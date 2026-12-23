class_name ChapelRoom
extends ChapelBrush
# her nave: the village stands in the black water, each behind a light

const FAR_WALL := preload(ART + "nave_bay.svg")
const ORGAN := preload(ART + "nave_end.svg")
const ORGAN_LIGHTS := preload(ART + "nave_end_lights.svg")
const SIDE := preload(ART + "side_wall.svg")
const ALTAR := preload(ART + "altar.svg")
const CANDLE := preload(ART + "candle.svg")
const CANDLES := preload(ART + "candles.svg")
const GLOW := preload("res://nodes/environment/world/bellwether/chapel/candle_glow.tres")
const DEAD: Array[Texture2D] = [preload(ART + "dead_a.svg"), preload(ART + "dead_b.svg")]
const BAY := 108.0
const BAYS := 4
const TOP := RIDGE + 8.0
const ALTAR_AT := Vector3(466.0, -224.0, 84.0)
# what is left of her back wall under the round window
const REAR_WALL := -424.0
const PEOPLE := 6
const PEOPLE_AT := Vector3(100.0, 48.0, 104.0)
const SWAY := 0.05
# x of the first light and to the next, they lie in three rows
const LIGHTS_AT := Vector2(92.0, 23.0)
const ROWS: Array[float] = [168.0, 74.0, 48.0]
const AFLOAT := 13
const BOWL := Vector2(28.0, 42.0)
const STANDS: Array[Vector3] = [Vector3(452.0, -146.0, 196.0), Vector3(552.0, -146.0, 196.0), Vector3(534.0, -224.0, 100.0)]
const STAND_FOOT := Vector2(42.0, 82.0)
# of the light each throws on the wall behind it, and of its image in the water
const SHINE := Vector2(190.0, 150.0)
const IMAGE := 0.34
const PIPES: Array[float] = [470.0, 490.0, 510.0]
const BREATH := 1.6

var _now := 0.0
var _rear := DeepSheet.new(Vector2.RIGHT, Vector2(0.0, (REAR_WALL - FLOOR) / SIDE.get_height()))
var _front := DeepSheet.new(Vector2.RIGHT, Vector2(0.0, (TOP - FLOOR) / SIDE.get_height()))


func room() -> void:
	_now = Time.get_ticks_msec() * 0.001
	_slab(BOARDS, 0.0, PIVOT.x * 2.0, TOP)
	_face(_rear, 0.0, REAR_WALL, 0.0)
	_face(_front, FRONT_WALL, TOP, pose.opens)
	for i in BAYS:
		_panel(FAR_WALL, Vector2(BAY * i, TOP), DEEP)
	_panel(ORGAN, Vector2(BAY * BAYS, TOP), DEEP)
	_panel(ORGAN_LIGHTS, Vector2(BAY * BAYS, TOP), DEEP, LIGHTS)
	_breathe()
	for i in PEOPLE:
		_glow(Vector3(PEOPLE_AT.x + PEOPLE_AT.y * i, WATER - 62.0, DEEP), 0.8 + 0.2 * _flicker(i), SHINE)
	_slab(BOARDS, 0.0, PIVOT.x * 2.0, FLOOR)
	if not pose.torn:
		_slab(POOL, POOL_ENDS.x, POOL_ENDS.y, WATER)
	_panel(ALTAR, Vector2(ALTAR_AT.x, ALTAR_AT.y), ALTAR_AT.z)
	for i in STANDS.size():
		_glow(STANDS[i] - Vector3(0.0, 40.0, 0.0), _flicker(i + 20), SHINE)
		_put(CANDLES, STANDS[i], STAND_FOOT, 1.0, _flicker(i + 20))
	_people()


# the far ones first
func _people() -> void:
	for i in AFLOAT:
		if i % ROWS.size() == 0:
			_light(i)
	for i in PEOPLE:
		var at := _over(Vector2(PEOPLE_AT.x + PEOPLE_AT.y * i, WATER + 5.0), PEOPLE_AT.z)
		_canvas.draw_set_transform_matrix(Transform2D(sin(pose.walked * 0.055 + i * 1.7) * SWAY + pose.lean, Vector2.ONE * size_at(at.z), 0.0, _seen(at)))
		_canvas.draw_texture(DEAD[i % 2], Vector2(-11.0, -38.0), BODY)
	for i in AFLOAT:
		if i % ROWS.size() != 0:
			_light(i)


func _light(i: int) -> void:
	if pose.torn:
		return
	var at := Vector3(LIGHTS_AT.x + LIGHTS_AT.y * i + 3.0 * sin(_now * 0.31 + i * 2.3), WATER + 1.2 * sin(_now * 1.3 + i * 1.9), ROWS[i % ROWS.size()])
	var flicker := _flicker(i)
	_put(CANDLE, at + Vector3(0.0, 2.0, 0.0), BOWL, -1.5, IMAGE * flicker)
	_put(CANDLE, at, BOWL, 1.0, flicker)


# tall below zero stands on its head
func _put(art: Texture2D, spot: Vector3, foot: Vector2, tall: float, bright: float) -> void:
	var size := size_at(spot.z)
	_canvas.draw_set_transform_matrix(Transform2D(pose.lean, Vector2(size, size * tall), 0.0, _seen(_over(Vector2(spot.x, spot.y), spot.z))))
	_canvas.draw_texture(art, -foot, LIGHTS if tall > 0.0 else Color(LIGHTS, bright))


func _glow(spot: Vector3, bright: float, wide: Vector2) -> void:
	_canvas.draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * size_at(spot.z), 0.0, _seen(_over(Vector2(spot.x, spot.y), spot.z))))
	_canvas.draw_texture_rect(GLOW, Rect2(wide * -0.5, wide), false, Color(LIGHTS, bright))


func _flicker(i: int) -> float:
	return 0.86 + 0.09 * sin(_now * 7.1 + i * 2.7) + 0.05 * sin(_now * 17.3 + i * 5.1)


# at each step of hers the bellows are trodden
func _breathe() -> void:
	var age := pose.breath / BREATH
	if age >= 1.0:
		return
	for i in PIPES.size():
		var at := Vector3(PIPES[i], -340.0 - 34.0 * sqrt(age) - 12.0 * (i % 2), DEEP)
		_canvas.draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * size_at(at.z), 0.0, _seen(_over(Vector2(at.x, at.y), at.z))))
		var wide := Vector2(60.0, 50.0) * (0.5 + age)
		_canvas.draw_texture_rect(GLOW, Rect2(wide * -0.5, wide), false, Color(PLAIN, 0.42 * (1.0 - age) * minf(age * 8.0, 1.0)))


# the inner side of an end wall, it turns about its foot
func _face(sheet: DeepSheet, x: float, top: float, turned: float) -> void:
	var foot := Vector2(x, FLOOR)
	_sheet(sheet, SIDE, foot, foot + Vector2(0.0, top - FLOOR).rotated(turned))
