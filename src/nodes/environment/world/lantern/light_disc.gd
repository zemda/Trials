class_name LightDisc
extends RefCounted
## the soft round texture every light in a level uses

const SIZE := 256.0

static var _texture: GradientTexture2D


static func texture() -> GradientTexture2D:
	if _texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(0.35, 0.35, 0.35), Color.BLACK])
		_texture = GradientTexture2D.new()
		_texture.gradient = gradient
		_texture.width = int(SIZE)
		_texture.height = int(SIZE)
		_texture.fill = GradientTexture2D.FILL_RADIAL
		_texture.fill_from = Vector2(0.5, 0.5)
		_texture.fill_to = Vector2(1.0, 0.5)
	return _texture


static func scale_for(radius: float) -> float:
	return radius * 2.0 / SIZE
