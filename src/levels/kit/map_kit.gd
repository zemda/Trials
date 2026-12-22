class_name MapKit
extends Resource

const BLACK_FILL := preload("res://assets/shaders/depth/black_fill.gdshader")

## every picture in it replaces the classic art of the same name
@export_dir var folder: String:
	set(value):
		folder = value
		textures.clear()
		for file in ResourceLoader.list_directory(value):
			if file.ends_with(".svg"):
				textures[StringName(file.get_basename())] = load(value.path_join(file))
## what the back plates of static objects are multiplied with
@export var plate_tint := Color(0.1, 0.11, 0.14, 1.0)
## the same for art drawn for the map, which is dark already
@export var art_shade := Color(0.6, 0.6, 0.65, 1.0)
## glow, rim and ring of the level exit
@export var exit_color := Color(0.5, 0.2, 0.75, 1.0)
## glow and rim of the mid-level teleports, kept apart from the exit's colour
@export var teleport_color := Color(0.3, 0.75, 0.8, 1.0)
## cloth of a checkpoint not reached yet and of the one just lit
@export var checkpoint_idle := Color(0.45, 0.45, 0.5, 1.0)
@export var checkpoint_lit := Color(1.0, 0.8, 0.45, 1.0)
## how the solid blocks of the map are drawn, the depth theme's own skin when empty
@export var block_skin: TileSkin

var textures: Dictionary[StringName, Texture2D] = {}

var _fill_material: ShaderMaterial


## the kit of the level a node is in, null for classic looks
static func of(node: Node) -> MapKit:
	while node != null and not node.has_method(&"kit"):
		node = node.get_parent()
	return null if node == null else node.call(&"kit")


## art drawn in black gets the kit's block fill behind its colours, classic when the level has no block skin
static func dress_fill(item: CanvasItem) -> void:
	var kit := of(item)
	if kit != null and kit.block_skin != null and kit.block_skin.fill != null:
		item.use_parent_material = false
		item.material = kit._black_fill()


## the kit's art for the key of a node in a level, the classic one when the level has no kit or the kit no such art
static func texture_for(node: Node, key: StringName, classic: Texture2D) -> Texture2D:
	var kit := of(node)
	return classic if kit == null else kit.textures.get(key, classic)


func has(key: StringName) -> bool:
	return textures.has(key)


func _black_fill() -> ShaderMaterial:
	if _fill_material == null:
		_fill_material = ShaderMaterial.new()
		_fill_material.shader = BLACK_FILL
		_fill_material.set_shader_parameter("fill", block_skin.fill)
		_fill_material.set_shader_parameter("tint", block_skin.tint)
	return _fill_material
