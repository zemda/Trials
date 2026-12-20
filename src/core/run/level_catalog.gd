class_name LevelCatalog
extends RefCounted

const LIST := preload("res://core/run/levels.tres")

static var levels: Array[LevelInfo]:
	get:
		return LIST.levels


static func first() -> String:
	return levels[0].path


static func index_of(path: String) -> int:
	for i in levels.size():
		if levels[i].path == path:
			return i
	return -1


static func find(path: String) -> LevelInfo:
	var index := index_of(path)
	return levels[index] if index >= 0 else null


## the catalog from path to the end, or just path for a scene outside it
static func route_from(path: String) -> PackedStringArray:
	var index := index_of(path)
	if index < 0:
		return PackedStringArray([path])
	return PackedStringArray(levels.slice(index).map(func(level: LevelInfo) -> String: return level.path))


## empty after the last level and for scenes that are not in the catalog
static func next_after(path: String) -> String:
	var index := index_of(path)
	if index < 0 or index + 1 >= levels.size():
		return ""
	return levels[index + 1].path
