class_name FloorShelf
extends RefCounted
## how the floors lie in a recording: a row for each, and every third step of those that moved

enum { FIRST, SIZE, LOOK }

## no node can have one of them
const FLOORS := "@floors"
const STEPS := "@steps"
const EVERY := 3
const MOVES := 32
const COLUMNS: Array[int] = [RecordedTrack.LOOK, RecordedTrack.X, RecordedTrack.Y, RecordedFloor.RUN_X, RecordedFloor.RUN_Y]
const UNITS: Array[int] = [1, RecordedFloor.SIDE, RecordedFloor.COARSE, RecordedFloor.SIDE, RecordedFloor.COARSE]


static func put_away(part: RecordingPart, floors: Array[RecordedFloor]) -> void:
	if floors.is_empty():
		return
	var heads := _table(FLOORS, LOOK + COLUMNS.size())
	var steps := _table(STEPS, COLUMNS.size())
	for track in floors:
		var moves := not track.is_still()
		if moves and not track.hangs():
			_measure_from_him(track, part.player)
		heads.rows.append_array([track.first, track.size()])
		var before := _in_units(track, 0)
		var head := before.duplicate()
		head[0] |= MOVES if moves else 0
		_shift(head, part.player.place_at(track.first), -1)
		heads.rows.append_array(head)
		if not moves:
			continue
		for row in _kept_rows(track.size()):
			var now := _in_units(track, row)
			for i in COLUMNS.size():
				steps.rows.append(now[i] - before[i])
			before = now
	part.tracks.append(heads)
	if not steps.rows.is_empty():
		part.tracks.append(steps)


static func take_out(part: RecordingPart) -> Array[RecordedFloor]:
	var floors: Array[RecordedFloor] = []
	var heads: RecordedTrack
	var steps: RecordedTrack
	for track in part.tracks:
		if track.path == FLOORS:
			heads = track
		elif track.path == STEPS:
			steps = track
	if heads == null:
		return floors
	var from := 0
	for at in range(0, heads.rows.size(), heads.columns):
		var one := RecordedFloor.new()
		one.first = heads.rows[at + FIRST]
		var now := heads.rows.slice(at + LOOK, at + heads.columns)
		var moves := now[0] & MOVES != 0
		_shift(now, part.player.place_at(one.first), 1)
		now[0] &= ~MOVES
		_lay_down(one, now, now, 1)
		if not moves:
			for i in heads.rows[at + SIZE] - 1:
				one.rows.append_array(one.row_at(0))
		else:
			var last := 0
			for row in _kept_rows(heads.rows[at + SIZE]):
				var next := now.duplicate()
				for i in COLUMNS.size():
					next[i] += steps.rows[from + i]
				from += COLUMNS.size()
				_lay_down(one, now, next, row - last)
				now = next
				last = row
			if not one.hangs():
				_measure_from_ground(one, part.player)
		floors.append(one)
	return floors


static func _table(path: String, columns: int) -> RecordedTrack:
	var table := RecordedTrack.new()
	table.path = path
	table.columns = columns
	return table


# after the first one
static func _kept_rows(size: int) -> Array[int]:
	var kept: Array[int] = []
	kept.assign(range(EVERY, size, EVERY))
	if (size - 1) % EVERY > 0:
		kept.append(size - 1)
	return kept


static func _in_units(track: RecordedFloor, row: int) -> PackedInt32Array:
	var values := PackedInt32Array()
	for i in COLUMNS.size():
		values.append(roundi(float(track.rows[row * track.columns + COLUMNS[i]]) / UNITS[i]))
	return values


# from where he is, small numbers take less room
static func _shift(head: PackedInt32Array, him: Vector2, way: int) -> void:
	var at := him * RecordedTrack.GRAIN
	if way > 0:
		head[1] += roundi(at.x / RecordedFloor.SIDE)
	if head[0] & MOVES == 0 or head[0] & RecordedFloor.HANGS != 0:
		var share := clampf((at.x - head[1] * RecordedFloor.SIDE) / maxf(head[3] * RecordedFloor.SIDE, 1.0), 0.0, 1.0)
		head[2] += way * roundi((at.y - head[4] * RecordedFloor.COARSE * share) / RecordedFloor.COARSE)
	if way < 0:
		head[1] -= roundi(at.x / RecordedFloor.SIDE)


static func _lay_down(track: RecordedFloor, from: PackedInt32Array, to: PackedInt32Array, rows: int) -> void:
	for row in range(1, rows + 1):
		var at := track.rows.size()
		track.rows.resize(at + track.columns)
		for i in range(1, COLUMNS.size()):
			track.rows[at + COLUMNS[i]] = roundi(lerpf(from[i], to[i], float(row) / rows) * UNITS[i])
		track.rows[at + RecordedTrack.LOOK] = to[0] if row == rows else from[0] & to[0]


# what carries him goes up and down with him, that way there is nothing to keep
static func _measure_from_him(track: RecordedFloor, him: RecordedPlayer) -> void:
	var last := 0
	for row in track.size():
		var at := row * track.columns + RecordedTrack.Y
		if track.carries(row):
			last = RecordedFloor.coarse(track.rows[at] + _down_to_him(track, row, him))
		track.rows[at] = last


static func _measure_from_ground(track: RecordedFloor, him: RecordedPlayer) -> void:
	var before := 0
	for row in track.size():
		var at := row * track.columns + RecordedTrack.Y
		if not track.carries(row):
			continue
		track.rows[at] -= _down_to_him(track, row, him)
		# he was in the air
		for between in range(before + 1, row):
			var share := float(between - before) / (row - before)
			var from := track.rows[before * track.columns + RecordedTrack.Y]
			track.rows[between * track.columns + RecordedTrack.Y] = roundi(lerpf(from, track.rows[at], share))
		before = row
	for row in range(before + 1, track.size()):
		track.rows[row * track.columns + RecordedTrack.Y] = track.rows[before * track.columns + RecordedTrack.Y]


# from its left end to where he is, less his own height
static func _down_to_him(track: RecordedFloor, row: int, him: RecordedPlayer) -> int:
	var at := row * track.columns
	var him_at := him.place_at(track.first + row) * track.grain
	var share := clampf((him_at.x - track.rows[at + RecordedTrack.X]) / maxf(track.rows[at + RecordedFloor.RUN_X], 1.0), 0.0, 1.0)
	return roundi(track.rows[at + RecordedFloor.RUN_Y] * share - him_at.y)
