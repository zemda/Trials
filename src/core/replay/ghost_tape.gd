class_name GhostTape
extends RefCounted

var _packed: Array[PackedByteArray] = []
var _ends := PackedFloat64Array()
var _index := -1
var _part: RecordingPart
var _ahead := BackgroundJob.new()
var _ahead_index := -1


func _init(parts: Array) -> void:
	for part: PackedByteArray in parts:
		if RecordingPart.is_readable(part):
			_packed.append(part)
			_ends.append(RecordingPart.end_of(part))
	_unpack_ahead(0)


func end() -> float:
	return _ends[-1] if not _ends.is_empty() else 0.0


func part_at(time: float) -> RecordingPart:
	if _part == null or time < _part.start or time > _part.end():
		_turn_to(_ends.bsearch(time))
	return _part if _part != null and time > _part.start - _part.interval else null


func paths() -> PackedStringArray:
	var found: Dictionary[String, bool] = {}
	for part in _packed:
		for path in RecordingPart.paths_in(part):
			found[path] = true
	return PackedStringArray(found.keys())


func _turn_to(index: int) -> void:
	if index == _index:
		return
	_index = index
	_part = null
	if index >= _packed.size():
		return
	_part = _ahead.finish() if index == _ahead_index else null
	if _part == null:
		_part = RecordingPart.unpack(_packed[index])
	_unpack_ahead(index + 1)


func _unpack_ahead(index: int) -> void:
	_ahead_index = index
	if index < _packed.size():
		_ahead.start(RecordingPart.unpack.bind(_packed[index]))
