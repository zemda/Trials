class_name FloorRecorder
extends RefCounted
## keeps the floors he uses for as long as he uses them

## px of what carries him and was gone before anybody saw it
const HELD := 40.0


class Stint:
	extends RefCounted
	var edge: FloorEdge
	var track := RecordedFloor.new()
	## samples since he left it
	var since := 0
	var from_feet := Vector2.ZERO
	var run := Vector2(HELD, 0.0)


var _player: Player
var _feet := Vector2.ZERO
var _mask := 0
var _on: Stint
var _left: Array[Stint] = []
var _floors: Array[RecordedFloor] = []
var _drawn: Array[Node2D] = []


## the copies of the recording show these floors themselves
func _init(player: Player, copied: Array[ReplayTrack]) -> void:
	_player = player
	for track in copied:
		if track.shows_floor():
			_drawn.append(track.target())
	_feet = Vector2(0.0, player.body_rect().end.y - player.global_position.y)


func begin_part() -> void:
	_on = null
	_left.clear()
	_floors.clear()


func sample(part: RecordingPart) -> void:
	var feet := _player.global_position + _feet
	var on := _carried_by(part, feet) if _player.is_carried else _stands_on(part, feet)
	if _on != null and _on != on:
		_left.append(_on)
	_on = on
	if on != null:
		_left.erase(on)
		on.since = 0
		_add(on, RecordedFloor.CARRIES)
	for i in range(_left.size() - 1, -1, -1):
		var stint := _left[i]
		stint.since += 1
		var is_gone := stint.edge == null or not stint.edge.read(_mask)
		if is_gone or stint.since > RecordedFloor.AROUND:
			stint.track.close(stint.since - 1, is_gone)
			_left.remove_at(i)
		else:
			_add(stint, 0)


func end_part(part: RecordingPart) -> void:
	for stint in _left:
		stint.track.close(stint.since, false)
	FloorShelf.put_away(part, _floors)


func _stands_on(part: RecordingPart, feet: Vector2) -> Stint:
	if not _player.can_process() or not _player.is_on_floor() or _player.is_dead:
		return null
	_mask = _player.collision_mask
	if _on != null and _on.edge != null and _on.edge.read(_mask) and _on.edge.holds(feet):
		_on.from_feet = _on.edge.left - feet
		_on.run = _on.edge.right - _on.edge.left
		return _on
	var edge := FloorEdge.under(_player, feet, _drawn)
	if edge == null:
		return null
	if _on != null and _on.edge != null and _on.edge.is_same(edge):
		_on.edge = edge
		return _on
	for stint in _left:
		if stint.edge != null and stint.edge.is_same(edge):
			stint.edge = edge
			return stint
	return _begin(part, edge, feet)


# he hangs on it and touches nothing
func _carried_by(part: RecordingPart, feet: Vector2) -> Stint:
	if _on == null:
		if not _player.is_on_floor():
			return null
		_on = _begin(part, null, feet)
		_on.from_feet = Vector2(-HELD * 0.5, 0.0)
	_on.edge = null
	return _on


func _begin(part: RecordingPart, edge: FloorEdge, feet: Vector2) -> Stint:
	var stint := Stint.new()
	stint.edge = edge
	stint.track.first = part.samples
	_floors.append(stint.track)
	if edge == null:
		return stint
	stint.from_feet = edge.left - feet
	stint.run = edge.right - edge.left
	return stint


func _add(stint: Stint, look: int) -> void:
	var left := stint.edge.left if stint.edge != null else _player.global_position + _feet + stint.from_feet
	var right := stint.edge.right if stint.edge != null else left + stint.run
	if stint.edge != null and stint.edge.hung != null:
		look |= RecordedFloor.HANGS
	stint.track.add(left, right, look)
