class_name LevelCatalog
extends RefCounted

static var levels: Array[Level] = [
	Level.new("res://levels/level01/Level01.tscn", "Level 01", "level_time_Level01"),
	Level.new("res://levels/level02/Level02.tscn", "Level 02", "level_time_Level02"),
	Level.new("res://levels/level03/Level03.tscn", "Level 03", "level_time_Level03"),
	Level.new("res://levels/level04/Level04.tscn", "Level 04", "level_time_Level04"),
	Level.new("res://levels/level05/Level05.tscn", "Level 05", "level_time_Level05"),
	Level.new("res://levels/level06/Level06.tscn", "Level 06", "level_time_Level06"),
	Level.new("res://levels/level07/Level07.tscn", "Level 07", "level_time_Level07"),
	Level.new("res://levels/level08/Level08.tscn", "Level 08", "level_time_Level08"),
	Level.new("res://levels/level09/Level09.tscn", "Level 09", "level_time_Level09"),
	Level.new("res://levels/level10/Level10.tscn", "Level 10", "level_time_Level10"),
	Level.new("res://levels/level11/Level11.tscn", "Level 11", "level_time_Level11"),
	Level.new("res://levels/level12/Level12.tscn", "Level 12", "level_time_Level12"),
]


class Level:
	var path: String
	var title: String
	var board: String

	func _init(scene_path: String, display_title: String, leaderboard_id: String) -> void:
		path = scene_path
		title = display_title
		board = leaderboard_id


static func first() -> String:
	return levels[0].path


static func index_of(path: String) -> int:
	for i in levels.size():
		if levels[i].path == path:
			return i
	return -1


static func find(path: String) -> Level:
	var index := index_of(path)
	return levels[index] if index >= 0 else null


## the catalog from path to the end, or just path for a scene outside it
static func route_from(path: String) -> PackedStringArray:
	var index := index_of(path)
	if index < 0:
		return PackedStringArray([path])
	return PackedStringArray(levels.slice(index).map(func(level: Level) -> String: return level.path))


## empty after the last level and for scenes that are not in the catalog
static func next_after(path: String) -> String:
	var index := index_of(path)
	if index < 0 or index + 1 >= levels.size():
		return ""
	return levels[index + 1].path
