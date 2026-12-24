class_name Guide
extends Resource

const ORIGIN_SLACK := 8.0

@export var legs: Array[GuideLeg] = []


static func path_for(level_scene: String) -> String:
	return level_scene.get_base_dir().path_join(level_scene.get_file().get_basename().to_lower() + "_guide.res")


static func load_for(level_scene: String) -> Guide:
	var path := path_for(level_scene)
	return load(path) as Guide if ResourceLoader.exists(path) else null


static func leg_for(level: LevelManager) -> GuideLeg:
	var guide := load_for(level.scene_file_path)
	return guide.leg_from(respawn_point(level)) if guide else null


static func respawn_point(level: LevelManager) -> Vector2:
	for checkpoint: Checkpoint in level.get_tree().get_nodes_in_group(Checkpoint.GROUP):
		if checkpoint.is_latest() and level.is_ancestor_of(checkpoint):
			return checkpoint.global_position
	return level.player_start_point.global_position


## one way through: legs behind the first way out are other ways on from the same flags
func duration() -> float:
	var total := 0.0
	for leg in legs:
		total += leg.duration()
		if leg.ends_in_exit:
			break
	return total


func leg_from(origin: Vector2) -> GuideLeg:
	for leg in legs:
		if leg.origin.distance_to(origin) < ORIGIN_SLACK and RecordingPart.is_readable(leg.recording):
			return leg
	return null


func passes(area: Rect2) -> bool:
	for leg in legs:
		var player := leg.player()
		for i in player.size():
			if area.has_point(player.place_at(i)):
				return true
	return false
