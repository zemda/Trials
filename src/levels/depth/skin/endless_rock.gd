class_name EndlessRock
extends DepthLayer
## Rock where the level has none, as far as one sees. The background rests for good.

const FAR := 32768.0

@export var rock: Texture2D


func build(context: DepthContext) -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED
	if context.background != null:
		context.background.cover(1.0)


func _draw() -> void:
	draw_texture_rect(rock, Rect2(-FAR, -FAR, 2.0 * FAR, 2.0 * FAR), true)
