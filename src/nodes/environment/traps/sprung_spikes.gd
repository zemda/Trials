class_name SprungSpikes
extends Node

const GROUP := &"sprung_spikes"
const SHADER: Shader = preload("res://nodes/environment/traps/sprung_spikes.gdshader")
const TOOTH_PITCH: float = 32.0

@export var art: Sprite2D

var teeth: int = 1

var _region := Rect2i()
# rows from the floor to the highest drawn texel, per column
var _heights := PackedInt32Array()
var _sunk := Vector4.ZERO
var _shift := Vector4.ZERO
var _material: ShaderMaterial


func _enter_tree() -> void:
	add_to_group(GROUP)


func texel() -> float:
	return art.global_transform.y.length()


func up() -> Vector2:
	return -art.global_transform.y.normalized()


func floor_point(tooth := -1) -> Vector2:
	var rect := art.get_rect()
	var across := rect.get_center().x
	if tooth >= 0:
		across = rect.position.x + rect.size.x * (tooth + 0.5) / teeth
	return art.to_global(Vector2(across, rect.end.y))


## reads the drawing once, before the first height_between()
func measure() -> void:
	if not _heights.is_empty():
		return
	_region = Rect2i(art.region_rect) if art.region_enabled else Rect2i(Vector2i.ZERO, Vector2i(art.texture.get_size()))
	var image := art.texture.get_image()
	if image.is_compressed():
		image.decompress()
	_heights.resize(_region.size.x)
	for x in _region.size.x:
		var y := 0
		while y < _region.size.y and image.get_pixel(_region.position.x + x, _region.position.y + y).a < 0.5:
			y += 1
		_heights[x] = _region.size.y - y
	teeth = clampi(roundi(_region.size.x * texel() / TOOTH_PITCH), 1, 4)


## how far above the floor a tooth reaches between two points, zero when none of it is there
func height_between(tooth: int, from: Vector2, to: Vector2) -> float:
	var left := art.get_rect().position.x
	var a := art.to_local(from).x - left
	var b := art.to_local(to).x - left
	var wide := floori(_region.size.x / float(teeth))
	var height := 0
	for x in range(maxi(floori(minf(a, b) + 0.01), tooth * wide), mini(ceili(maxf(a, b) - 0.01), (tooth + 1) * wide)):
		height = maxi(height, _heights[x])
	return height * texel()


## whole texels down into the floor, negative lifts
func sink(tooth: int, texels: int) -> void:
	if int(_sunk[tooth]) != texels:
		_sunk[tooth] = texels
		_show(&"sunk", _sunk)


func shake(tooth: int, texels: int) -> void:
	if int(_shift[tooth]) != texels:
		_shift[tooth] = texels
		_show(&"shift", _shift)


func _show(parameter: StringName, value: Vector4) -> void:
	if _material == null:
		_dress()
	_material.set_shader_parameter(parameter, value)


# the depth copies share the material, so they give way together
func _dress() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"region", Vector4(_region.position.x, _region.position.y, _region.size.x, _region.size.y))
	_material.set_shader_parameter(&"teeth", teeth)
	for sprite: Sprite2D in art.get_parent().find_children("*", "Sprite2D", true, false):
		sprite.material = _material
