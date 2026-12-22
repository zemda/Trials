extends Node
# the stills a take was asked for with shots=

const WORLD := Vector2(56, 64)
const CENTRE := Vector2(0, -14)
const ZOOM := 4

var _options := {}
var _ticks := {}


func setup(options: Dictionary) -> void:
	_options = options
	for part in (options.get("shots", "") as String).split(",", false):
		var bounds := part.split("-")
		for tick in range(int(bounds[0]), int(bounds[bounds.size() - 1]) + 1):
			_ticks[tick] = true


func shoot(tick: int) -> void:
	if not _ticks.has(tick):
		return
	RenderingServer.force_draw(false)
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s_%03d.png" % [_options.get("out", "/tmp"), _options.get("take", "ground"), tick]
	if _options.has("full"):
		var view := get_viewport().get_visible_rect().size * float(_options.get("full"))
		image.resize(int(view.x), int(view.y), Image.INTERPOLATE_LANCZOS)
		image.save_png(path)
		return
	_round_player(image).save_png(path)


func _round_player(image: Image) -> Image:
	var canvas := get_viewport().get_canvas_transform()
	var to_image := image.get_size().x / get_viewport().get_visible_rect().size.x
	var at: Vector2 = canvas * (GameManager.get_player().global_position + CENTRE) * to_image
	var world := WORLD
	if _options.has("crop"):
		var parts := (_options.get("crop") as String).split_floats(",")
		world = Vector2(parts[0], parts[1])
	var zoom := int(_options.get("shot_zoom", str(ZOOM)))
	var size := Vector2i((world * canvas.get_scale().x * to_image).round())
	var shot := image.get_region(Rect2i(Vector2i(at) - size / 2, size))
	shot.resize(int(world.x) * zoom, int(world.y) * zoom, Image.INTERPOLATE_NEAREST)
	return shot
