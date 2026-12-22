class_name ChapelBody
extends ChapelBrush

const BAY := preload(ART + "bay.svg")
const BAY_LIGHTS := preload(ART + "bay_lights.svg")
const TOWER := preload(ART + "tower.svg")
const TOWER_LIGHTS := preload(ART + "tower_lights.svg")
const FAR_WALL := preload(ART + "nave_bay.svg")
const ORGAN := preload(ART + "nave_end.svg")
const ORGAN_LIGHTS := preload(ART + "nave_end_lights.svg")
const BOARDS := preload(ART + "boards.svg")
const ALTAR := preload(ART + "altar.svg")
const END_WALL := preload(ART + "end_wall.svg")
const POOL := preload(ART + "pool.svg")
const DEAD: Array[Texture2D] = [preload(ART + "dead_a.svg"), preload(ART + "dead_b.svg")]
const BAY_WIDE := 108.0
const BAYS := 4
const WATER := -150.0
const POOL_ENDS := Vector2(48.0, 390.0)
const POOL_FRONT := 22.0
const WAVES := 32
const ALTAR_AT := Vector3(466.0, -224.0, 84.0)
# round the pool, gone when she comes down
const LIP := Vector2(388.0, -160.0)
const BREAKS := 130.0
# what is left of her back wall under the round window and over it
const REAR_WALL := Vector2(-424.0, -136.0)
const REAR_HEAD := Vector2(-528.0, -512.0)
const FRONT_WALL := 560.0
# plain stone over the organ
const STONE_UV := Vector2(0.96, 0.33)
# of the sill stands over her floor
const PARAPET := 32.0
const PEOPLE := 6
const PEOPLE_AT := Vector3(70.0, 54.0, 104.0)
const SWAY := 0.05


func room() -> void:
	_slab(BOARDS, 0.0, PIVOT.x * 2.0, RIDGE + 8.0)
	_face(0.0, REAR_WALL.x, 0.0)
	_face(FRONT_WALL, RIDGE + 8.0, pose.opens)
	for i in BAYS:
		_panel(FAR_WALL, Vector2(BAY_WIDE * i, RIDGE + 8.0), DEEP)
	_panel(ORGAN, Vector2(BAY_WIDE * BAYS, RIDGE + 8.0), DEEP)
	_panel(ORGAN_LIGHTS, Vector2(BAY_WIDE * BAYS, RIDGE + 8.0), DEEP, LIGHTS)
	_slab(BOARDS, 0.0, PIVOT.x * 2.0, FLOOR)
	if not pose.torn:
		_slab(POOL, POOL_ENDS.x, POOL_ENDS.y, WATER)
	_panel(ALTAR, Vector2(ALTAR_AT.x, ALTAR_AT.y), ALTAR_AT.z)
	for i in PEOPLE:
		var sway := sin(pose.walked * 0.055 + i * 1.7) * SWAY
		var at := _over(Vector2(PEOPLE_AT.x + PEOPLE_AT.y * i, WATER + 5.0), PEOPLE_AT.z)
		_canvas.draw_set_transform_matrix(Transform2D(sway + pose.lean, Vector2.ONE * size_at(at.z), 0.0, _seen(at)))
		_canvas.draw_texture(DEAD[i % 2], Vector2(-11.0, -38.0), BODY)


func belly() -> void:
	_slab(BOARDS, 0.0, PIVOT.x * 2.0, BELLY)


func walls() -> void:
	_wall(Vector2(-20.0, REAR_WALL.x), REAR_WALL.y - REAR_WALL.x)
	_wall(Vector2(-20.0, REAR_HEAD.x), REAR_HEAD.y - REAR_HEAD.x)
	_canvas.draw_set_transform_matrix(Transform2D(pose.opens + pose.lean, _seen(_over(Vector2(FRONT_WALL, FLOOR), 0.0))))
	_canvas.draw_texture(END_WALL, Vector2(-4.0, -END_WALL.get_height()), BODY)
	if pose.drop < BREAKS:
		_panel(END_WALL, LIP, 0.0, BODY, Rect2(5.0, 0.0, 14.0, 16.0))
	_beam(SILL_AT.x, HOLE.x)
	_beam(HOLE.y, SILL_AT.x + SILL.get_width())
	if not pose.torn:
		_beam(HOLE.x, HOLE.y)
		if pose.inside > 0.0:
			_pool_front()
		return
	for side: float in [-1.0, 1.0]:
		var at := _over(Vector2(HOLE.x if side < 0.0 else HOLE.y, FLOOR + 6.0), 0.0)
		_canvas.draw_set_transform_matrix(Transform2D(Vector2(0.0, side), Vector2(-side, 0.0) * 0.8, _seen(at)) * Transform2D(0.0, Vector2(-32.0, -10.0)))
		_canvas.draw_texture(STUMP, Vector2.ZERO, BODY)


func facade() -> void:
	for i in BAYS:
		_panel(BAY, Vector2(BAY_WIDE * i, RIDGE), 0.0)
		_panel(BAY_LIGHTS, Vector2(BAY_WIDE * i, RIDGE), 0.0, LIGHTS)
	_panel(TOWER, Vector2(428.0, RIDGE - 16.0), 0.0)
	_panel(TOWER_LIGHTS, Vector2(428.0, RIDGE - 16.0), 0.0, LIGHTS)


func _beam(from: float, to: float) -> void:
	var cut := PARAPET * pose.inside
	_panel(SILL, Vector2(from, SILL_AT.y + cut), 0.0, BODY, Rect2(from - SILL_AT.x, cut, to - from, SILL.get_height() - cut))


func _wall(top: Vector2, tall: float) -> void:
	_panel(END_WALL, top, 0.0, BODY, Rect2(0.0, 0.0, END_WALL.get_width(), tall))


# the inner side of an end wall, it turns about its foot
func _face(x: float, top: float, turned: float) -> void:
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	for corner in 4:
		var is_far := corner == 1 or corner == 2
		var up := Vector2(0.0, 0.0 if corner > 1 else top - FLOOR).rotated(turned)
		_quad[corner] = _seen(_over(Vector2(x, FLOOR) + up, DEEP if is_far else 0.0))
		_quad_uv[corner] = Vector2(STONE_UV.x * float(is_far), STONE_UV.y * float(corner > 1))
	_canvas.draw_colored_polygon(_quad, BODY, _quad_uv, ORGAN)


func _pool_front() -> void:
	_canvas.draw_set_transform_matrix(Transform2D(pose.lean, _seen(_over(Vector2(0.0, WATER), 0.0))))
	var wide := POOL_ENDS.y - POOL_ENDS.x
	_canvas.draw_texture_rect(POOL, Rect2(POOL_ENDS.x, 0.0, wide, POOL_FRONT), true, Color(BODY, pose.inside))
	_line.resize(WAVES + 1)
	for i in WAVES + 1:
		var x := POOL_ENDS.x + wide * i / WAVES
		_line[i] = Vector2(x, sin(x * 0.07 + pose.walked * 0.11) * 1.2 + sin(x * 0.031 - pose.walked * 0.07) * 1.4)
	_canvas.draw_polyline(_line, Color(PLAIN, 0.6 * pose.inside), 1.5)
