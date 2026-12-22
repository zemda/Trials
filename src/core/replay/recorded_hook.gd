class_name RecordedHook
extends RecordedTrack
## where the head of the grappling hook was, from the first shot of a part on

## no node can have it
const PATH := "@hook"


func _init() -> void:
	path = PATH


static func in_part(part: RecordingPart) -> RecordedTrack:
	for track in part.tracks:
		if track.path == PATH and track.columns == RecordedTrack.POSE:
			return track
	return null


func add(hook: GrapplingHook) -> void:
	var at := rows.size()
	rows.resize(at + columns)
	var anchor := hook.get_anchor()
	if anchor == null:
		if at > 0:
			rows[at + X] = rows[at + X - columns]
			rows[at + Y] = rows[at + Y - columns]
		return
	var place := anchor.global_position + hook.bite_offset()
	rows[at + X] = roundi(place.x * grain)
	rows[at + Y] = roundi(place.y * grain)
	rows[at + LOOK] = 0 if anchor.is_fading() else SHOWN
