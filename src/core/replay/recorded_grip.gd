class_name RecordedGrip
extends RefCounted
## his hands on a rope at each tick, between the samples of a recording too

var part: RecordingPart

var _tick := 0
var _ticks_per_row := 1


func turn_to(recording: RecordingPart, time: float, delta: float) -> void:
	part = recording
	_tick = roundi((time - part.start) / delta)
	_ticks_per_row = maxi(roundi(part.interval / delta), 1)


func row_in(ticks: int) -> float:
	return clampf(float(_tick + ticks) / _ticks_per_row, 0.0, part.samples - 1)


func is_on_row(ticks: int) -> bool:
	return posmod(_tick + ticks, _ticks_per_row) == 0


func is_held_in(ticks: int) -> bool:
	var row := int(row_in(ticks))
	if is_on_row(ticks) or row + 1 >= part.samples:
		return _holds(row)
	return _holds(row) if _changes_on(row + 1) else _holds(row + 1)


func climbs_in(ticks: int) -> bool:
	return FigureState.has(part.player.figure_at(ceili(row_in(ticks))), FigureState.CLIMBS)


func up_in(ticks: int) -> Vector2:
	return RigStateCodec.decode_dir(part.player.figure_at(int(row_in(ticks))))


func hands_in(ticks: int) -> Vector2:
	return _hands_at(row_in(ticks))


## round the point the rope hangs from, a straight way from sample to sample would cut the arc
## `pulled` is how far a tight rope pulls him in a tick, 0 on a slack one
func hands_round(pivot: Vector2, ticks: int, pulled: float, climb: float) -> Vector2:
	var at := row_in(ticks)
	var row := int(at)
	var straight := _hands_at(at)
	if is_on_row(ticks) or row + 1 >= part.samples:
		return straight
	# the tick after he took it he still flies on
	if posmod(_tick + ticks, _ticks_per_row) == 1 and row > 0 and _holds(row) and _changes_on(row):
		return _hands_at(row) + (_hands_at(row) - _hands_at(row - 1)) / _ticks_per_row
	var from := pivot.distance_to(_hands_at(row))
	var to := pivot.distance_to(_hands_at(row + 1))
	var reach := lerpf(from, to, at - row)
	if pulled > 0.0:
		var done := (at - row) * _ticks_per_row
		var climbs_on := _climbed_from(row + 1, pivot, climb) * (_ticks_per_row - done)
		reach = minf(reach, maxf(from - pulled * done, to - climbs_on))
	return pivot + pivot.direction_to(straight) * reach


func _climbed_from(row: int, pivot: Vector2, climb: float) -> float:
	if row + 1 >= part.samples or not _holds(row + 1) or not FigureState.has(part.player.figure_at(row), FigureState.CLIMBS):
		return 0.0
	var moved := (pivot.distance_to(_hands_at(row + 1)) - pivot.distance_to(_hands_at(row))) / _ticks_per_row
	return clampf(moved, -climb, climb)


func _holds(row: int) -> bool:
	return part.player.figure_at(row) & RigStateCodec.BIT_ROPE != 0


func _changes_on(row: int) -> bool:
	return FigureState.has(part.player.figure_at(row), FigureState.GRIP_CHANGED)


func _hands_at(row: float) -> Vector2:
	return part.player.place_between(row) + Vector2(0.0, -Rope.GRIP_HEIGHT)
