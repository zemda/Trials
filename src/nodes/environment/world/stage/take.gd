class_name Take
extends RefCounted
## What he does on the stage once he has left his place, one sample a tick, kept by the recorder of the replays.

## back on his place he begins anew
var forgives := false

var _player: Player
var _recorder: PartRecorder
var _from: Vector2
var _head_start: float
var _interval := 1.0 / Engine.physics_ticks_per_second
var _most: int
var _longest_rest: float
var _rested := 0
var _last := Vector2.INF
var _ends_at := 0
var _is_broken_off := false
var _wardrobe: Array[Node]


## seconds, only the end of a longer take is kept and a longer rest is cut short
func _init(player: Player, from: Vector2, head_start: float, longest: float, longest_rest: float) -> void:
	_player = player
	_from = from
	_head_start = head_start
	_recorder = PartRecorder.new(player)
	_most = roundi(longest / _interval)
	_longest_rest = longest_rest / _interval
	_wardrobe = GameManager.get_tree().get_nodes_in_group(Costume.GROUP)


## he has left his place
func has_begun() -> bool:
	return _recorder.part != null


func is_home() -> bool:
	return _player.global_position.distance_to(_from) < _head_start


## tick is where the round of the others stands
func add(tick := 0) -> void:
	var here := _player.global_position
	_rested = _rested + 1 if here == _last else 0
	_last = here
	var is_at_home := is_home()
	if is_at_home and forgives:
		_recorder.take()
	if _recorder.part == null:
		_is_broken_off = _is_broken_off and not is_at_home and not _wardrobe.any(_is_worn)
		if is_at_home or _is_broken_off:
			return
		_recorder.begin(0.0, _interval)
	if _rested > _longest_rest:
		return
	_ends_at = tick
	_note_what_he_wears()
	_recorder.sample()
	if _recorder.part.samples > _most:
		_forget_a_second()


## what he did counts for nothing, he begins anew once he is back or has put something on
func break_off() -> void:
	_recorder.take()
	_is_broken_off = true


## null when he never left his place, its start is a time in the round
func finish() -> RecordingPart:
	var part := _recorder.take()
	if part != null:
		part.start = (_ends_at - part.samples + 1) * _interval
	return part


func _is_worn(costume: Costume) -> bool:
	return costume.is_worn


# a track without a movement of its own, as long as he has it on
func _note_what_he_wears() -> void:
	for costume: Costume in _wardrobe:
		if not costume.is_on_him():
			continue
		var path := WornTrack.path_of(costume)
		var part := _recorder.part
		if part.tracks.is_empty() or part.tracks[-1].path != path:
			part.tracks.append(WornTrack.new(path, part.samples))
		part.tracks[-1].rows.resize(part.tracks[-1].rows.size() + RecordedTrack.POSE)


func _forget_a_second() -> void:
	var part := _recorder.part
	var ticks := roundi(1.0 / _interval)
	part.player.rows = part.player.rows.slice(ticks * part.player.columns)
	part.samples -= ticks
	for track in part.tracks:
		track.rows = track.rows.slice(maxi(ticks - track.first, 0) * track.columns)
		track.first = maxi(track.first - ticks, 0)
