class_name DepthContext
extends RefCounted

const PLAYER_GROUP := &"Player"

var level: Node2D
var ground: TileMapLayer
var grid: SolidGrid
var back_scale := 0.88
var quality := DepthQuality.FULL
var player: Node2D
var watch: ForegroundWatch

var _zones: Array[Rect2] = []
var _walled_outside := false
var _walled_inside := false


func read_background(background: Background) -> void:
	_zones = background.zones()
	_walled_outside = background.map_theme.kind == BackgroundTheme.Kind.WALLS
	_walled_inside = background.zone_theme.kind == BackgroundTheme.Kind.WALLS


func is_walled(world: Vector2) -> bool:
	for zone in _zones:
		if zone.has_point(world):
			return _walled_inside
	return _walled_outside


## false when a zone edge cuts the row between left and right, so cells need testing one by one
func is_row_uniform(world_y: float, left: float, right: float) -> bool:
	for zone in _zones:
		if world_y >= zone.position.y and world_y < zone.end.y and (zone.position.x > left or zone.end.x < right):
			return false
	return true

