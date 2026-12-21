class_name GhostRun
extends RefCounted

const MAGIC: int = 0x31484754
const VERSION: int = 3
const SAMPLE_SIZE: int = 16
const HEADER_SIZE: int = 15
const GHOST_DIR: String = "user://ghosts"
const FLAG_FLIP: int = 1
const FLAG_VISIBLE: int = 2

var level_time: float = 0.0
var times: PackedFloat32Array = PackedFloat32Array()
var positions: PackedVector2Array = PackedVector2Array()
var anim_ids: PackedByteArray = PackedByteArray()
var flags: PackedByteArray = PackedByteArray()
var rig_states: PackedInt32Array = PackedInt32Array()
var anim_names: PackedStringArray = PackedStringArray()
var world: WorldTrack = null


func sample_count() -> int:
	return times.size()


func add_sample(time: float, pos: Vector2, anim: String, flip_h: bool, visible: bool, rig_state: int) -> void:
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
	rig_states.append(rig_state & 0xFFFF)


func samples_from(first: int) -> Dictionary:
	return {
		"times": times.slice(first),
		"positions": positions.slice(first),
		"anim_ids": anim_ids.slice(first),
		"flags": flags.slice(first),
		"rig_states": rig_states.slice(first),
		"anim_names": anim_names,
	}


func add_samples(samples: Dictionary) -> void:
	times.append_array(samples.times)
	positions.append_array(samples.positions)
	anim_ids.append_array(samples.anim_ids)
	flags.append_array(samples.flags)
	rig_states.append_array(samples.rig_states)
	anim_names = samples.anim_names


func anim_at(i: int) -> String:
	return anim_names[anim_ids[i]] if anim_names.size() > 0 else ""


func flip_at(i: int) -> bool:
	return (flags[i] & FLAG_FLIP) != 0


func visible_at(i: int) -> bool:
	return (flags[i] & FLAG_VISIBLE) != 0


func rig_state_at(i: int) -> int:
	return rig_states[i]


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
		buf.put_u16(rig_states[i])
	if world != null and not world.tracks.is_empty():
		var world_bytes := world.to_bytes()
		buf.put_u32(world_bytes.size())
		buf.put_data(world_bytes)
	else:
		buf.put_u32(0)
	return buf.data_array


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
	# compare as 64-bit so a huge bogus count cannot overflow the check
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
		run.rig_states.append(buf.get_u16())
	if buf.get_position() + 4 > bytes.size():
		return null
	var world_len := buf.get_u32()
	if buf.get_position() + world_len > bytes.size():
		return null
	if world_len > 0:
		var chunk := buf.get_data(world_len)
		run.world = WorldTrack.from_bytes(chunk[1] as PackedByteArray)
		if run.world == null:
			return null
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
