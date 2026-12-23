class_name LevelCatalog
extends RefCounted

const LIST := preload("res://core/run/levels.tres")

static var levels: Array[LevelInfo]:
	get:
		return LIST.levels


static func first() -> String:
	return levels[0].path


static func index_of(scene: String) -> int:
	for i in levels.size():
		if levels[i].scenes().has(scene):
			return i
	return -1


static func find(scene: String) -> LevelInfo:
	var index := index_of(scene)
	return levels[index] if index >= 0 else null


## the first scene stands for the whole level, one outside the catalog is a level of its own
static func level_of(scene: String) -> String:
	var level := find(scene)
	return level.path if level != null else scene


static func is_epilogue(scene: String) -> bool:
	var level := find(scene)
	return level != null and level.epilogue.has(scene)


static func scenes() -> PackedStringArray:
	var all := PackedStringArray()
	for level in levels:
		all.append_array(level.scenes())
	return all


static func route_from(scene: String) -> PackedStringArray:
	var all := scenes()
	return all.slice(all.find(scene)) if all.has(scene) else PackedStringArray([scene])


## empty after the last level and for scenes that are not in the catalog
static func next_after(scene: String) -> String:
	var index := index_of(scene)
	if index < 0 or index + 1 >= levels.size():
		return ""
	return levels[index + 1].path
