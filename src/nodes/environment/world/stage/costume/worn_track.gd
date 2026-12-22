class_name WornTrack
extends RecordedTrack
## From when to when he had a costume on, empty rows that pack to nothing.


static func path_of(costume: Costume) -> String:
	return String(LevelManager.of(costume).get_path_to(costume))


func _init(of: String, from: int) -> void:
	path = of
	first = from
