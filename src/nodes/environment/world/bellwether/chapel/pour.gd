class_name Pour
extends Object
## what falls out of something, its picture is drawn out as it gets faster

const SLICES := 7


## at: where it leaves, size: how wide and how far down. since: s since the first of it, dry: s since the last of it, below 0 while it runs
## shift: where in the picture, ends: how it is torn where it begins and stops
static func draw(canvas: CanvasItem, art: Texture2D, at: Vector2, size: Vector2, gravity: float, since: float, dry: float, rate: float, tone := Color.WHITE, shift := 0.0, ends: Texture2D = null) -> void:
	var half := gravity * 0.5
	var down := sqrt(size.y / half)
	var first := minf(since, down)
	var last := maxf(dry, 0.0)
	if last >= first:
		return
	var step := (first - last) / SLICES
	for i in SLICES:
		var age := last + step * i
		var top := half * age * age
		var foot := half * (age + step) * (age + step)
		canvas.draw_texture_rect_region(art, Rect2(at.x, at.y + top, size.x, foot - top), Rect2(shift, fposmod((age - since) * rate, art.get_height()), size.x, step * rate), tone)
	if ends == null:
		return
	var tall := ends.get_height()
	if last > 0.0:
		canvas.draw_texture_rect_region(ends, Rect2(at.x, at.y + half * last * last - tall, size.x, tall), Rect2(shift, 0.0, size.x, tall), tone)
	if since < down:
		canvas.draw_texture_rect_region(ends, Rect2(at.x, at.y + half * first * first, size.x, -tall), Rect2(shift, 0.0, size.x, tall), tone)
