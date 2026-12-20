class_name WorldTrack
extends RefCounted

const MAGIC: int = 0x31545754
const VERSION: int = 2
const FIRST_POSE_VERSION: int = 2
const HEADER_SIZE: int = 12
const POS_SCALE: float = 8.0
const ROT_SCALE: float = 256.0 / TAU
const INV_ROT_SCALE: float = TAU / 256.0

const CH_POS: int = 1
const CH_ROT: int = 2
const CH_FLAGS: int = 4

const FLAG_VISIBLE: int = 1
const FLAG_FLIP: int = 2

const OP_HOLD_MAX: int = 128
const OP_CHANGE: int = 0x80
const OP_POS_S8: int = 1
const OP_POS_S16: int = 2
const OP_POS_ABS: int = 3
const OP_ROT: int = 4
const OP_FLAGS: int = 8


class Track:
	extends RefCounted
	var path: String = ""
	var channels: int = 0
	var positions: PackedVector2Array = PackedVector2Array()
	var rotations: PackedFloat32Array = PackedFloat32Array()
	var flags: PackedByteArray = PackedByteArray()

	func pos_at(i: int) -> Vector2:
		return positions[0] if positions.size() == 1 else positions[i]

	func rot_at(i: int) -> float:
		return rotations[0] if rotations.size() == 1 else rotations[i]

	func flags_at(i: int) -> int:
		return flags[0] if flags.size() == 1 else flags[i]

	func visible_at(i: int) -> bool:
		return (flags_at(i) & FLAG_VISIBLE) != 0

	func flip_at(i: int) -> bool:
		return (flags_at(i) & FLAG_FLIP) != 0


var sample_count: int = 0
var tracks: Array[Track] = []
var poses: Array[PoseTrack] = []
var textures: TextureTable = TextureTable.new()


static func quantize_pos(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * POS_SCALE), roundi(p.y * POS_SCALE))


static func dequantize_pos(qx: int, qy: int) -> Vector2:
	return Vector2(float(qx) / POS_SCALE, float(qy) / POS_SCALE)


static func quantize_rot(rad: float) -> int:
	return posmod(roundi(rad * ROT_SCALE), 256)


static func dequantize_rot(qr: int) -> float:
	return float(qr) * INV_ROT_SCALE


func find_track(path: String) -> Track:
	for track in tracks:
		if track.path == path:
			return track
	return null


func find_pose(path: String) -> PoseTrack:
	for pose in poses:
		if pose.path == path:
			return pose
	return null


func to_bytes() -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	buf.put_u32(MAGIC)
	buf.put_u16(VERSION)
	buf.put_u32(sample_count)
	buf.put_u16(tracks.size())
	for track in tracks:
		_write_track(buf, track)
	PoseCodec.write(buf, textures, poses)
	return buf.data_array


func _write_track(buf: StreamPeerBuffer, track: Track) -> void:
	var utf8 := track.path.to_utf8_buffer()
	buf.put_u16(utf8.size())
	buf.put_data(utf8)
	buf.put_u8(track.channels)
	if sample_count == 0:
		return
	var p0 := quantize_pos(track.pos_at(0))
	var r0 := quantize_rot(track.rot_at(0))
	var f0 := track.flags_at(0)
	buf.put_32(p0.x)
	buf.put_32(p0.y)
	buf.put_u8(r0)
	buf.put_u8(f0)
	if track.channels == 0 or sample_count <= 1:
		return
	var prev_x := p0.x
	var prev_y := p0.y
	var prev_r := r0
	var prev_f := f0
	var hold := 0
	for i in range(1, sample_count):
		var p := quantize_pos(track.pos_at(i)) if (track.channels & CH_POS) != 0 else Vector2i(prev_x, prev_y)
		var r := quantize_rot(track.rot_at(i)) if (track.channels & CH_ROT) != 0 else prev_r
		var f := track.flags_at(i) if (track.channels & CH_FLAGS) != 0 else prev_f
		var dx := p.x - prev_x
		var dy := p.y - prev_y
		var dr := r != prev_r
		var df := f != prev_f
		if dx == 0 and dy == 0 and not dr and not df:
			hold += 1
			if hold == OP_HOLD_MAX:
				buf.put_u8(hold - 1)
				hold = 0
			continue
		if hold > 0:
			buf.put_u8(hold - 1)
			hold = 0
		var op := OP_CHANGE
		var pos_mode := 0
		if dx != 0 or dy != 0:
			if dx >= -128 and dx <= 127 and dy >= -128 and dy <= 127:
				pos_mode = OP_POS_S8
			elif dx >= -32768 and dx <= 32767 and dy >= -32768 and dy <= 32767:
				pos_mode = OP_POS_S16
			else:
				pos_mode = OP_POS_ABS
			op |= pos_mode
		if dr:
			op |= OP_ROT
		if df:
			op |= OP_FLAGS
		buf.put_u8(op)
		if pos_mode == OP_POS_S8:
			buf.put_8(dx)
			buf.put_8(dy)
		elif pos_mode == OP_POS_S16:
			buf.put_16(dx)
			buf.put_16(dy)
		elif pos_mode == OP_POS_ABS:
			buf.put_32(p.x)
			buf.put_32(p.y)
		if dr:
			buf.put_u8(r)
		if df:
			buf.put_u8(f)
		prev_x = p.x
		prev_y = p.y
		prev_r = r
		prev_f = f
	if hold > 0:
		buf.put_u8(hold - 1)


static func from_bytes(bytes: PackedByteArray) -> WorldTrack:
	if bytes.size() < HEADER_SIZE:
		return null
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	buf.data_array = bytes
	if buf.get_u32() != MAGIC:
		return null
	var version := buf.get_u16()
	if version < 1 or version > VERSION:
		return null
	var world := WorldTrack.new()
	world.sample_count = buf.get_u32()
	var count := buf.get_u16()
	for _t in count:
		var track := _read_track(buf, bytes.size(), world.sample_count)
		if track == null:
			return null
		world.tracks.append(track)
	if version >= FIRST_POSE_VERSION and not PoseCodec.read(buf, bytes.size(), world.sample_count, world.textures, world.poses):
		return null
	return world


static func _read_track(buf: StreamPeerBuffer, size: int, count: int) -> Track:
	if buf.get_position() + 3 > size:
		return null
	var path_len := buf.get_u16()
	if buf.get_position() + path_len + 1 > size:
		return null
	var chunk := buf.get_data(path_len)
	var track := Track.new()
	track.path = (chunk[1] as PackedByteArray).get_string_from_utf8()
	track.channels = buf.get_u8()
	if count == 0:
		return track
	if buf.get_position() + 10 > size:
		return null
	var x := buf.get_32()
	var y := buf.get_32()
	var r := buf.get_u8()
	var f := buf.get_u8()
	var has_pos := (track.channels & CH_POS) != 0
	var has_rot := (track.channels & CH_ROT) != 0
	var has_flags := (track.channels & CH_FLAGS) != 0
	track.positions.resize(count if has_pos else 1)
	track.rotations.resize(count if has_rot else 1)
	track.flags.resize(count if has_flags else 1)
	track.positions[0] = dequantize_pos(x, y)
	track.rotations[0] = dequantize_rot(r)
	track.flags[0] = f
	if track.channels == 0 or count <= 1:
		return track
	var i := 1
	while i < count:
		if buf.get_position() >= size:
			return null
		var op := buf.get_u8()
		if op < OP_CHANGE:
			var run_end := mini(i + op + 1, count)
			var pos := dequantize_pos(x, y)
			var rot := dequantize_rot(r)
			while i < run_end:
				if has_pos:
					track.positions[i] = pos
				if has_rot:
					track.rotations[i] = rot
				if has_flags:
					track.flags[i] = f
				i += 1
			continue
		var pos_mode := op & OP_POS_ABS
		if pos_mode == OP_POS_S8:
			if buf.get_position() + 2 > size:
				return null
			x += buf.get_8()
			y += buf.get_8()
		elif pos_mode == OP_POS_S16:
			if buf.get_position() + 4 > size:
				return null
			x += buf.get_16()
			y += buf.get_16()
		elif pos_mode == OP_POS_ABS:
			if buf.get_position() + 8 > size:
				return null
			x = buf.get_32()
			y = buf.get_32()
		if (op & OP_ROT) != 0:
			if buf.get_position() + 1 > size:
				return null
			r = buf.get_u8()
		if (op & OP_FLAGS) != 0:
			if buf.get_position() + 1 > size:
				return null
			f = buf.get_u8()
		if has_pos:
			track.positions[i] = dequantize_pos(x, y)
		if has_rot:
			track.rotations[i] = dequantize_rot(r)
		if has_flags:
			track.flags[i] = f
		i += 1
	return track
