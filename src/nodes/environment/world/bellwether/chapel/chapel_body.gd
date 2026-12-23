class_name ChapelBody
extends ChapelBrush

const END_WALL := preload(ART + "end_wall.svg")
const POOL_FRONT := 22.0
const WAVES := 32
# round the pool, gone when she comes down
const LIP := Vector2(388.0, -160.0)
const BREAKS := 130.0
# what is left of her back wall under the round window and over it
const REAR_WALL := Vector2(-424.0, -136.0)
const REAR_HEAD := Vector2(-528.0, -512.0)
# of the sill stands over her floor
const PARAPET := 32.0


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


func _beam(from: float, to: float) -> void:
	var cut := PARAPET * pose.inside
	_panel(SILL, Vector2(from, SILL_AT.y + cut), 0.0, BODY, Rect2(from - SILL_AT.x, cut, to - from, SILL.get_height() - cut))


func _wall(top: Vector2, tall: float) -> void:
	_panel(END_WALL, top, 0.0, BODY, Rect2(0.0, 0.0, END_WALL.get_width(), tall))


func _pool_front() -> void:
	_canvas.draw_set_transform_matrix(Transform2D(pose.lean, _seen(_over(Vector2(0.0, WATER), 0.0))))
	var wide := POOL_ENDS.y - POOL_ENDS.x
	_canvas.draw_texture_rect(POOL, Rect2(POOL_ENDS.x, 0.0, wide, POOL_FRONT), true, Color(BODY, pose.inside))
	_line.resize(WAVES + 1)
	for i in WAVES + 1:
		var x := POOL_ENDS.x + wide * i / WAVES
		_line[i] = Vector2(x, sin(x * 0.07 + pose.walked * 0.11) * 1.2 + sin(x * 0.031 - pose.walked * 0.07) * 1.4)
	_canvas.draw_polyline(_line, Color(PLAIN, 0.6 * pose.inside), 1.5)
