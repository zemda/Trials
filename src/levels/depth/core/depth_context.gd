class_name DepthContext
extends RefCounted

const LIMIT_MARGIN := 8.0

var level: Node2D
var background: Background
var ground: TileMapLayer
var grid: SolidGrid
var back_scale := 0.88
var quality := DepthQuality.FULL
var player: Node2D
var watch: ForegroundWatch
var light: PlaceLight
var shapes: PlayShapes
var front_mask: Texture2D
var wall_scale := 0.0
var windows: Array[WallWindow] = []
var pacer: FramePacer

var _zones: Array[Rect2] = []
var _walled_outside := false
var _walled_inside := false


func is_seen(surface: Vector2, away: Vector2i) -> bool:
	var manager := level as LevelManager
	if manager == null:
		return true
	return surface.y > manager.camera_limit_top + LIMIT_MARGIN if away == Vector2i.UP else surface.y < manager.camera_limit_bottom - LIMIT_MARGIN


func read_background(from: Background) -> void:
	background = from
	_zones = background.bounded_zones()
	_walled_outside = background.map_theme.kind == BackgroundTheme.Kind.WALLS
	_walled_inside = background.zone_theme.kind == BackgroundTheme.Kind.WALLS


func walled_area() -> Rect2:
	if _walled_outside or _zones.is_empty():
		return ScreenQuad.EVERYWHERE
	return _zones.reduce(func(all: Rect2, zone: Rect2) -> Rect2: return all.merge(zone))


func is_walled(world: Vector2) -> bool:
	for zone in _zones:
		if zone.has_point(world):
			return _walled_inside
	return _walled_outside


func depth_in_walls(world: Vector2) -> float:
	if _walled_inside == _walled_outside:
		return INF if _walled_outside else -INF
	var depth := ZoneArea.depth_in(_zones, world)
	return depth if _walled_inside else -depth


func is_row_uniform(world_y: float, left: float, right: float) -> bool:
	for zone in _zones:
		if world_y >= zone.position.y and world_y < zone.end.y and (zone.position.x > left or zone.end.x < right):
			return false
	return true

