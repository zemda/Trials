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
# tiles without a body that hide a room, they look like the ground around it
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
	_material.set_shader_parameter("edge_mask", ImageTexture.create_from_image(_grid.to_image(_grid.fade_bytes(_grid.steps_from(false, _skin.reach + 2), _skin.reach))))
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
	for cell in _ground.get_used_cells():
		if _ground.get_cell_source_id(cell) != MAIN_ATLAS:
			continue
		if not _grid.is_solid(cell + Vector2i.UP) and not _hazard_at(space, cell + Vector2i.UP):
			_lips.append(cell)
		if not _grid.is_solid(cell + Vector2i.DOWN):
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
		for cell in _lips:
			_piece(_skin.lip, cell, Vector2(0.0, -_skin.lip_above))
	if _skin.under != null:
		for cell in _unders:
			_piece(_skin.under, cell, Vector2(0.0, SolidGrid.TILE - _skin.under_inside))


func _piece(sheet: Texture2D, cell: Vector2i, shift: Vector2) -> void:
	var variants := maxi(1, floori(sheet.get_width() / float(PIECE)))
	var pick := absi(hash(cell)) % variants
	var at := _grid.cell_rect(cell).position + shift
	draw_texture_rect_region(sheet, Rect2(at, Vector2(PIECE, sheet.get_height())), Rect2(pick * PIECE, 0, PIECE, sheet.get_height()))


func _hazard_at(space: PhysicsDirectSpaceState2D, cell: Vector2i) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = _grid.cell_rect(cell).get_center()
	query.collision_mask = PhysicsLayers.mask_of(PhysicsLayers.HAZARDS)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return not space.intersect_point(query, 1).is_empty()
