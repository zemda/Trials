class_name PortalVisual
extends RefCounted

const GLOW := preload("res://assets/shaders/background_glow.gdshader")
const SURFACE := preload("res://assets/shaders/portal_surface.gdshader")

static var _noises: Dictionary[float, NoiseTexture2D] = {}


static func square(rect_name: String, size: float, color: Color, layer: int, shader: Shader, params: Dictionary) -> ColorRect:
	return panel(rect_name, Vector2(size, size), color, layer, shader, params)


static func panel(rect_name: String, size: Vector2, color: Color, layer: int, shader: Shader, params: Dictionary) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = rect_name
	rect.size = size
	rect.position = -rect.size / 2.0
	rect.color = color
	rect.z_index = layer
	var shaded := ShaderMaterial.new()
	shaded.shader = shader
	for param: String in params:
		shaded.set_shader_parameter(param, params[param])
	rect.material = shaded
	return rect


static func glow(size: float, color: Color, radius: float) -> ColorRect:
	return square("Glow", size, color, -1, GLOW, {"color": color, "glow_radius": radius, "glow_intensity": 0.5})


static func surface(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("noise", noise(0.12))
	return material


static func noise(frequency: float) -> NoiseTexture2D:
	if not _noises.has(frequency):
		_noises[frequency] = _new_noise(frequency)
	return _noises[frequency]


static func _new_noise(frequency: float) -> NoiseTexture2D:
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	var source := FastNoiseLite.new()
	source.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	source.frequency = frequency
	texture.noise = source
	return texture
