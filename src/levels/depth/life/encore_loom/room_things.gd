class_name RoomThings
extends RefCounted
## What stands in the room somebody on a plane lives behind.


static func find(inhabitant: Node, type: String) -> Array[Node]:
	var region := (inhabitant.get_viewport().get_parent() as Vista).region
	return LevelManager.of(inhabitant).find_children("*", type, true, false).filter(func(thing: Node2D) -> bool: return region.has_point(thing.global_position))


static func is_one_out(threads: Array[HeelThread]) -> bool:
	for thread in threads:
		if thread.age >= 0:
			return true
	return false
