class_name TurnedPart
extends RefCounted
## What he did, seen from the other side.


static func of(part: RecordingPart, middle: float) -> RecordingPart:
	var track := part.player
	for row in track.size():
		var at := row * track.columns
		track.rows[at + RecordedTrack.X] = roundi(2.0 * middle * track.grain) - track.rows[at + RecordedTrack.X]
		track.rows[at + RecordedTrack.LOOK] ^= RecordedTrack.FLIPPED
	return part
