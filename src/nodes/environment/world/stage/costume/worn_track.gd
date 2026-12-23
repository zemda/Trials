class_name WornTrack
extends RecordedTrack


static func path_of(costume: Costume) -> String:
	return String(LevelManager.of(costume).get_path_to(costume))


func _init(of: String, from: int) -> void:
	path = of
	first = from
