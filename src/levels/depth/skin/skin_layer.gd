class_name SkinLayer
extends DepthLayer

const SHADER := preload("res://assets/shaders/depth/skin.gdshader")
const MAIN_ATLAS := 1
const PIECE := 16

## Redraws the solid ground with the skin's textures, off keeps the classic black blocks.
@export var enabled := false
## used when the level's map kit has no block skin
@export var skin: TileSkin

var _skin: TileSkin
var _ground: TileMapLayer
var _covers: Array[TileMapLayer] = []
var _grid: SolidGrid
var _plain: Material
var _material := ShaderMaterial.new()
var _lips: Array[Vector2i] = []
var _unders: Array[Vector2i] = []


func build(context: DepthContext) -> void:
	var kit := MapKit.of(self)
	_skin = kit.block_skin if kit != null and kit.block_skin != null else skin
	if not enabled or _skin == null:
		set_physics_process(false)
		return
	_ground = context.ground
	_grid = context.grid
	_plain = _ground.material
	_material.shader = SHADER
	set_physics_process(true)
	_material.set_shader_parameter("fill", _skin.fill)
	_material.set_shader_parameter("edge_mask", ImageTexture.create_from_image(_grid.to_image(_grid.fade_from(false, _skin.reach))))
	_material.set_shader_parameter("grid_origin", _grid.world_origin)
	_material.set_shader_parameter("cell_size", float(SolidGrid.TILE))
	_material.set_shader_parameter("tint", _skin.tint)
	_material.set_shader_parameter("deep", _skin.deep)
	_material.set_shader_parameter("core", _skin.core)
	_material.set_shader_parameter("glow", _skin.glow)
	_material.set_shader_parameter("outline", _skin.outline)
	if _skin.foot != null:
		_material.set_shader_parameter("foot", _skin.foot)
		_material.set_shader_parameter("foot_top", _skin.foot_top)
	_ground.material = _material
	_covers.assign(_ground.get_parent().find_children("*", "TileMapLayer", true, false).filter(func(layer: TileMapLayer) -> bool: return not layer.collision_enabled))
	for cover in _covers:
		cover.material = _material


func _ready() -> void:
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	set_physics_process(false)
	var space := get_world_2d().direct_space_state
	var hazards := PhysicsPointQueryParameters2D.new()
	hazards.collision_mask = PhysicsLayers.mask_of(PhysicsLayers.HAZARDS)
	hazards.collide_with_areas = true
	hazards.collide_with_bodies = false
	var open_above := _set_of(_grid.edge(Vector2i.UP))
	var open_below := _set_of(_grid.edge(Vector2i.DOWN))
	for cell in _ground.get_used_cells_by_id(MAIN_ATLAS):
		if open_above.has(cell) and not _hazard_at(space, hazards, cell + Vector2i.UP):
			_lips.append(cell)
		if open_below.has(cell):
			_unders.append(cell)
	queue_redraw()


func _exit_tree() -> void:
	super()
	if _ground != null:
		_ground.material = _plain
	for cover in _covers:
		cover.material = _plain


func _draw() -> void:
	if _skin == null:
		return
	if _skin.lip != null:
		_pieces(_skin.lip, _lips, Vector2(0.0, -_skin.lip_above))
	if _skin.under != null:
		_pieces(_skin.under, _unders, Vector2(0.0, SolidGrid.TILE - _skin.under_inside))


func _pieces(sheet: Texture2D, cells: Array[Vector2i], shift: Vector2) -> void:
	var variants := maxi(1, floori(sheet.get_width() / float(PIECE)))
	var height := sheet.get_height()
	var size := Vector2(PIECE, height)
	for cell in cells:
		var pick := absi(hash(cell)) % variants
		draw_texture_rect_region(sheet, Rect2(_grid.cell_rect(cell).position + shift, size), Rect2(pick * PIECE, 0, PIECE, height))


func _set_of(cells: Array[Vector2i]) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		found[cell] = true
	return found


func _hazard_at(space: PhysicsDirectSpaceState2D, hazards: PhysicsPointQueryParameters2D, cell: Vector2i) -> bool:
	hazards.position = _grid.cell_rect(cell).get_center()
	return not space.intersect_point(hazards, 1).is_empty()
