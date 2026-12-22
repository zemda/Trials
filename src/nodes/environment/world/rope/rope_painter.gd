class_name RopePainter

## a dark edge either side of the links, so the rope reads over the white player it hangs in front of
const EDGE_OFFSETS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT]


static func paint(canvas: Node2D, points: PackedVector2Array, link: Texture2D) -> void:
	for shift in EDGE_OFFSETS:
		paint_links(canvas, points, link, shift, Color.BLACK)
	paint_links(canvas, points, link, Vector2.ZERO, Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO)


static func paint_links(canvas: Node2D, points: PackedVector2Array, link: Texture2D, shift: Vector2, colour: Color) -> void:
	var half_size := link.get_size() / 2.0
	for i in points.size() - 1:
		var start := canvas.to_local(points[i])
		var span := canvas.to_local(points[i + 1]) - start
		var angle := 0.0 if span.is_zero_approx() else span.angle() - PI / 2.0
		canvas.draw_set_transform(start + Rope.LINK_SPRITE_OFFSET.rotated(angle), angle + PI)
		canvas.draw_texture(link, -half_size + shift, colour)
