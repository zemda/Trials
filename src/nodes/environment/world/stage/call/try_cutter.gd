class_name TryCutter
extends RefCounted
## Cuts what was recorded of a scene into his tries, one track for each.

const MOST := 60
## samples he stands still at most
const RESTS := 15
const SHORTEST := 8

var _from: float
var _to: float
var _tries: Array[RecordedPlayer] = []
var _open := RecordedPlayer.new()
var _time := -INF
var _rested := 0


func _init(from: float, to: float) -> void:
	_from = from
	_to = to


## the last ones, the one that made it is the last of them. Reads files, so in the background
func cut(files: PackedStringArray, recording: int) -> Array[RecordedPlayer]:
	for file in files:
		var saved: Variant = SaveFile.read(file)
		if not saved is Dictionary or saved.get("recording") != recording:
			continue
		var packed: PackedByteArray = saved.packed
		if RecordingPart.is_readable(packed) and RecordingPart.end_of(packed) > _from and RecordingPart.start_of(packed) < _to:
			_add(RecordingPart.unpack(packed, true))
	_end_try()
	return _tries.slice(-MOST)


func _add(part: RecordingPart) -> void:
	var track := part.player
	for row in part.samples:
		var time := part.start + row * part.interval
		# parts lie over each other a little
		if time < _time + part.interval * 0.5 or time < _from:
			continue
		if time > _to:
			return
		if time > _time + part.interval * 3.0 or not track.is_shown_at(row):
			_end_try()
		_time = time
		if track.is_shown_at(row):
			_add_row(track, row)


func _add_row(track: RecordedPlayer, row: int) -> void:
	var size := _open.size()
	if size > 0:
		var moved := track.place_at(row).distance_squared_to(_open.place_at(size - 1))
		if moved > RecordedTrack.JUMP * RecordedTrack.JUMP:
			_end_try()
		_rested = _rested + 1 if moved < 0.01 else 0
		if _rested > RESTS:
			return
	_open.rows.append_array(track.rows.slice(row * track.columns, (row + 1) * track.columns))


func _end_try() -> void:
	if _open.size() >= SHORTEST:
		_tries.append(_open)
	_open = RecordedPlayer.new()
	_rested = 0
