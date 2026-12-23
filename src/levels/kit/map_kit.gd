class_name MapKit
extends Resource

const BLACK_FILL := preload("res://assets/shaders/depth/black_fill.gdshader")
## what the player can use, the same blue as the slit of a hook
const USE_LIGHT := Color("4a7dff")
const DOUBLE_EDGE := Color(1.0, 0.165, 0.24)

## every picture in it replaces the classic art of the same name
@export_dir var folder: String:
	set(value):
		folder = value
		textures.clear()
		for file in ResourceLoader.list_directory(value):
			if file.get_extension() in ["svg", "png"]:
				textures[StringName(file.get_basename())] = load(value.path_join(file))
## what the back plates of static objects are multiplied with
@export var plate_tint := Color(0.1, 0.11, 0.14, 1.0)
## the same for art drawn for the map, which is dark already
@export var art_shade := Color(0.6, 0.6, 0.65, 1.0)
## edge of the player's figure where it is turned against him
@export var double_edge := DOUBLE_EDGE
## glow, rim and ring of the level exit
@export var exit_color := Color(0.5, 0.2, 0.75, 1.0)
## glow and rim of the mid-level teleports, kept apart from the exit's colour
@export var teleport_color := Color(0.3, 0.75, 0.8, 1.0)
## cloth of a checkpoint not reached yet and of the one just lit
@export var checkpoint_idle := Color(0.45, 0.45, 0.5, 1.0)
@export var checkpoint_lit := Color(1.0, 0.8, 0.45, 1.0)
## tint of the grey dust that crushers and falling stones raise
@export var dust := Color.WHITE
## colours of the rising water: glint_a, glint_b, bubble_color, foam_color, calm_color
@export var tide: Dictionary[StringName, Color] = {}
## how the solid blocks of the map are drawn, the depth theme's own skin when empty
@export var block_skin: TileSkin

var textures: Dictionary[StringName, Texture2D] = {}

var _fill_material: ShaderMaterial


## the kit of the level a node is in, null for classic looks
static func of(node: Node) -> MapKit:
	while node != null and not node.has_method(&"kit"):
		node = node.get_parent()
	return null if node == null else node.call(&"kit")


## the light line round the ground, what is drawn in ink takes it too
func edge_color() -> Color:
	return Color.WHITE if block_skin == null else block_skin.outline


static func edge_of(node: Node) -> Color:
	var kit := of(node)
	return Color.WHITE if kit == null else kit.edge_color()


## art drawn in black gets the kit's block fill behind its colours, classic when the level has no block skin
static func dress_fill(item: CanvasItem) -> void:
	var kit := of(item)
	if kit != null and kit.block_skin != null and kit.block_skin.fill != null:
		item.use_parent_material = false
		item.material = kit._black_fill()


static func double_edge_of(node: Node) -> Color:
	var kit := of(node)
	return DOUBLE_EDGE if kit == null else kit.double_edge


static func dust_of(node: Node) -> Color:
	var kit := of(node)
	return kit.dust if kit != null else Color.WHITE


## the kit's own picture for the key, else the black of the classic one is filled
static func dress(sprite: Sprite2D, key: StringName) -> void:
	var kit := of(sprite)
	if kit != null and kit.has(key):
		sprite.texture = kit.textures[key]
	else:
		dress_fill(sprite)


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
		_fill_material.set_shader_parameter("edge", edge_color())
	return _fill_material
