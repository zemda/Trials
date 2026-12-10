class_name GhostRun
extends RefCounted
## A recorded run: samples of the player's pose over level time, plus a compact
## binary file format.
##
## Layout (little endian):
##   u32 magic "TGH1" | u16 version | f32 level_time | u32 sample_count | u8 anim_count
##   anim_count x (u8 length, utf8 bytes)
##   sample_count x (f32 time, f32 x, f32 y, u8 anim_index, u8 flags)   = 14 bytes each
## flags: bit0 = flip_h, bit1 = visible.

const MAGIC: int = 0x31484754 # "TGH1"
const VERSION: int = 1
const SAMPLE_SIZE: int = 14
const HEADER_SIZE: int = 15
const GHOST_DIR: String = "user://ghosts"
const FLAG_FLIP: int = 1
const FLAG_VISIBLE: int = 2

var level_time: float = 0.0
var times: PackedFloat32Array = PackedFloat32Array()
var positions: PackedVector2Array = PackedVector2Array()
var anim_ids: PackedByteArray = PackedByteArray()
var flags: PackedByteArray = PackedByteArray()
var anim_names: PackedStringArray = PackedStringArray()


func sample_count() -> int:
	return times.size()


func add_sample(time: float, pos: Vector2, anim: String, flip_h: bool, visible: bool) -> void:
	var idx := anim_names.find(anim)
	if idx == -1:
		if anim_names.size() >= 255:
			idx = 0
		else:
			anim_names.append(anim)
			idx = anim_names.size() - 1
	times.append(time)
	positions.append(pos)
	anim_ids.append(idx)
	flags.append((FLAG_FLIP if flip_h else 0) | (FLAG_VISIBLE if visible else 0))


func anim_at(i: int) -> String:
	return anim_names[anim_ids[i]] if anim_names.size() > 0 else ""


func flip_at(i: int) -> bool:
	return (flags[i] & FLAG_FLIP) != 0


func visible_at(i: int) -> bool:
	return (flags[i] & FLAG_VISIBLE) != 0


func to_bytes() -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	buf.put_u32(MAGIC)
	buf.put_u16(VERSION)
	buf.put_float(level_time)
	buf.put_u32(times.size())
	buf.put_u8(anim_names.size())
	for name in anim_names:
		var utf8 := name.to_utf8_buffer()
		buf.put_u8(mini(utf8.size(), 255))
		buf.put_data(utf8.slice(0, 255))
	for i in times.size():
		buf.put_float(times[i])
		buf.put_float(positions[i].x)
		buf.put_float(positions[i].y)
		buf.put_u8(anim_ids[i])
		buf.put_u8(flags[i])
	return buf.data_array


## Returns null for anything that is not a complete, current-version ghost.
## All lengths are checked up front so a truncated file never reads past the end.
static func from_bytes(bytes: PackedByteArray) -> GhostRun:
	if bytes.size() < HEADER_SIZE:
		return null
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	buf.data_array = bytes
	if buf.get_u32() != MAGIC:
		return null
	if buf.get_u16() != VERSION:
		return null
	var run := GhostRun.new()
	run.level_time = buf.get_float()
	var count := buf.get_u32()
	var anim_count := buf.get_u8()
	for i in anim_count:
		if buf.get_position() + 1 > bytes.size():
			return null
		var length := buf.get_u8()
		if buf.get_position() + length > bytes.size():
			return null
		var chunk := buf.get_data(length)
		run.anim_names.append((chunk[1] as PackedByteArray).get_string_from_utf8())
	# Compare as 64-bit so a huge bogus count cannot overflow the check.
	if bytes.size() - buf.get_position() < count * SAMPLE_SIZE:
		return null
	for i in count:
		var t := buf.get_float()
		var x := buf.get_float()
		var y := buf.get_float()
		var anim_idx := buf.get_u8()
		var fl := buf.get_u8()
		run.times.append(t)
		run.positions.append(Vector2(x, y))
		run.anim_ids.append(anim_idx)
		run.flags.append(fl)
	return run


static func path_for_level(level_path: String) -> String:
	return GHOST_DIR.path_join(level_path.get_file().get_basename() + ".ghost")


func save_to(path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(to_bytes())
	file.close()
	return true


static func load_from(path: String) -> GhostRun:
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	return from_bytes(bytes)
