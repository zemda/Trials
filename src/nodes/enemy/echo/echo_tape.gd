class_name EchoTape
extends RefCounted
## The player's last moments, one sample per tick, in a ring as long as the longest echo delay.
## A sample holds what the ghost recorder takes (position, animation, facing, shown) plus the frame and the hook or rope line.

const MAX_LINE := 10
const JUMP := 40.0
const FLAG_CUT := 4
const FLAG_GAP := 8

var size: int
var first_tick := 0
var last_tick := -1
var anim_names := PackedStringArray()

var _positions := PackedVector2Array()
var _anims := PackedByteArray()
var _frames := PackedByteArray()
var _flags := PackedByteArray()
var _line_sizes := PackedByteArray()
var _lines := PackedVector2Array()


func _init(ticks: int) -> void:
	size = maxi(ticks, 2)
	_positions.resize(size)
	_anims.resize(size)
	_frames.resize(size)
	_flags.resize(size)
	_line_sizes.resize(size)
	_lines.resize(size * MAX_LINE)


func clear() -> void:
	first_tick = 0
	last_tick = -1


func has(tick: int) -> bool:
	return last_tick >= 0 and tick >= first_tick and tick <= last_tick and last_tick - tick < size \
			and (_flags[tick % size] & FLAG_GAP) == 0


func oldest() -> int:
	return maxi(first_tick, last_tick - size + 1)


func record(tick: int, pos: Vector2, anim: String, frame: int, flip: bool, shown: bool, line: PackedVector2Array) -> void:
	var follows := last_tick >= 0 and tick == last_tick + 1
	var flags := (GhostRun.FLAG_FLIP if flip else 0) | (GhostRun.FLAG_VISIBLE if shown else 0)
	if follows and _positions[last_tick % size].distance_to(pos) > JUMP:
		flags |= FLAG_CUT
	if last_tick >= 0 and tick > last_tick + 1 and tick - last_tick < size:
		for skipped in range(last_tick + 1, tick):
			_flags[skipped % size] = FLAG_GAP
	elif not follows:
		first_tick = tick
	var i := tick % size
	_positions[i] = pos
	_anims[i] = _anim_index(anim)
	_frames[i] = clampi(frame, 0, 255)
	_flags[i] = flags
	var count := mini(line.size(), MAX_LINE)
	_line_sizes[i] = count
	for k in count:
		_lines[i * MAX_LINE + k] = line[k]
	last_tick = tick


func position_at(tick: int) -> Vector2:
	return _positions[tick % size]


func anim_at(tick: int) -> String:
	return anim_names[_anims[tick % size]] if not anim_names.is_empty() else ""


func frame_at(tick: int) -> int:
	return _frames[tick % size]


func flip_at(tick: int) -> bool:
	return (_flags[tick % size] & GhostRun.FLAG_FLIP) != 0


func shown_at(tick: int) -> bool:
	return (_flags[tick % size] & GhostRun.FLAG_VISIBLE) != 0


## The sample was taken after a jump the player did not walk, such as a portal.
func cut_at(tick: int) -> bool:
	return (_flags[tick % size] & FLAG_CUT) != 0


func line_at(tick: int) -> PackedVector2Array:
	var i := tick % size
	var count: int = _line_sizes[i]
	if count == 0:
		return PackedVector2Array()
	return _lines.slice(i * MAX_LINE, i * MAX_LINE + count)


## A longer tape with the same samples.
func grown(ticks: int) -> EchoTape:
	var bigger := EchoTape.new(maxi(ticks, size))
	bigger.anim_names = anim_names
	if last_tick < 0:
		return bigger
	for tick in range(oldest(), last_tick + 1):
		var i := tick % size
		var j := tick % bigger.size
		bigger._positions[j] = _positions[i]
		bigger._anims[j] = _anims[i]
		bigger._frames[j] = _frames[i]
		bigger._flags[j] = _flags[i]
		bigger._line_sizes[j] = _line_sizes[i]
		for k in MAX_LINE:
			bigger._lines[j * MAX_LINE + k] = _lines[i * MAX_LINE + k]
	bigger.first_tick = oldest()
	bigger.last_tick = last_tick
	return bigger


func _anim_index(anim: String) -> int:
	var idx := anim_names.find(anim)
	if idx != -1:
		return idx
	if anim_names.size() >= 255:
		return 0
	anim_names.append(anim)
	return anim_names.size() - 1
