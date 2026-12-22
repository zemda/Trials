class_name CreatureLight
extends RefCounted
## the light a body carries and the dark it stands in. they hang on parts of it, behind the blocks and before the walls

const SHADER := preload("res://assets/shaders/creature_light.gdshader")
const BEHIND := -1
## how much brighter it gets with a breath and with a beat of the heart, and how fast that beat fades (1/s)
const BREATH := 0.3
const FLARE := 0.8
const FADES := 9.0
## share of it that comes or goes in a second
const CHANGES := 4.0
## a part may be drawn that much finer than the map
const FINEST := 3.0

static var _look: ShaderMaterial

var _glow: RID
var _dark: RID
var _flare := 0.0
var _share := 1.0
var _wanted := 1.0


## parts in the order of the sheet, what names none hangs on the whole body
func _init(skin: CreatureSkin, sheet: CreatureSheet, whole: RID, parts: Array[RID]) -> void:
	if not skin.lit:
		return
	var glow_from := sheet.names.find(sheet.glow_from)
	var dark_from := sheet.names.find(sheet.dark_from)
	var tint := sheet.glow_tint if sheet.glow_tint.a > 0.0 else skin.life
	if sheet.dark > 0.0:
		_dark = _pool(parts[dark_from] if dark_from >= 0 else whole, sheet.dark_size, Color(0.0, 0.0, 0.0, sheet.dark))
	if sheet.glow > 0.0:
		_glow = _pool(parts[glow_from] if glow_from >= 0 else whole, Vector2(sheet.glow_reach, sheet.glow_reach), Color(tint * sheet.glow, 0.0))


## breath from -1 to 1
func step(breath: float, delta: float) -> void:
	if _share != _wanted:
		_share = move_toward(_share, _wanted, CHANGES * delta)
		_dim()
	if _glow.is_valid():
		_flare *= exp(-FADES * delta)
		var bright := _share * (1.0 + BREATH * breath + _flare)
		RenderingServer.canvas_item_set_modulate(_glow, Color(bright, bright, bright))


## for one that hangs on no part
func move(at: Vector2) -> void:
	var place := Transform2D(0.0, at)
	if _dark.is_valid():
		RenderingServer.canvas_item_set_transform(_dark, place)
	if _glow.is_valid():
		RenderingServer.canvas_item_set_transform(_glow, place)


func flare() -> void:
	_flare = FLARE


## 0 for one that hides or is dead
func shine(share: float) -> void:
	_wanted = share


## as it should be at once
func cut() -> void:
	_share = _wanted
	_dim()


func _dim() -> void:
	if _dark.is_valid():
		RenderingServer.canvas_item_set_modulate(_dark, Color(1.0, 1.0, 1.0, _share))


func _pool(parent: RID, half: Vector2, color: Color) -> RID:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = SHADER
	var item := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(item, parent)
	RenderingServer.canvas_item_set_z_index(item, BEHIND)
	RenderingServer.canvas_item_set_visibility_layer(item, PlayShapes.SHADOWLESS)
	RenderingServer.canvas_item_set_material(item, _look.get_rid())
	RenderingServer.canvas_item_add_rect(item, Rect2(-half, half * 2.0), color)
	RenderingServer.canvas_item_set_custom_rect(item, true, Rect2(-half, half * 2.0).grow(maxf(half.x, half.y) * (FINEST - 1.0)))
	return item


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for item: RID in [_glow, _dark]:
			if item.is_valid():
				RenderingServer.free_rid(item)
