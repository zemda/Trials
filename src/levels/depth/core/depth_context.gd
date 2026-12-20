class_name DepthContext
extends RefCounted

const Background := preload("res://levels/background/background.gd")

var level: Node2D
var ground: TileMapLayer
var grid: SolidGrid
var back_scale := 0.88
var quality := DepthQuality.FULL
var player: Node2D

var _zones: Array[Rect2] = []
var _cave_outside := false
var _cave_inside := false


func read_background(background: Background) -> void:
	_zones = background.zones()
	_cave_outside = _is_walls(background.scenery)
	_cave_inside = _is_walls(background.zone_scenery)


func is_cave(world: Vector2) -> bool:
	for zone in _zones:
		if zone.has_point(world):
			return _cave_inside
	return _cave_outside


## false when a zone edge cuts the row between left and right, so cells need testing one by one
func is_row_uniform(world_y: float, left: float, right: float) -> bool:
	for zone in _zones:
		if world_y >= zone.position.y and world_y < zone.end.y and (zone.position.x > left or zone.end.x < right):
			return false
	return true


func _is_walls(look: Background.Scenery) -> bool:
	return Background.theme_of(look).kind == BackgroundTheme.Kind.WALLS
