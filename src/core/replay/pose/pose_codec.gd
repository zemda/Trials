class_name PoseCodec
extends RefCounted

const MAX_PATH: int = 1024


static func write(buf: StreamPeerBuffer, table: TextureTable, poses: Array[PoseTrack]) -> void:
	buf.put_u16(table.paths.size())
	for texture_path in table.paths:
		_put_string(buf, texture_path)
	buf.put_u16(poses.size())
	for pose in poses:
		_put_string(buf, pose.path)
		buf.put_u16(pose.stride)
		var raw := _pack(pose)
		var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
		buf.put_u32(raw.size())
		buf.put_u32(packed.size())
		buf.put_data(packed)


static func read(buf: StreamPeerBuffer, size: int, count: int, table: TextureTable, poses: Array[PoseTrack]) -> bool:
	if buf.get_position() + 2 > size:
		return false
	var paths := PackedStringArray()
	for _t in buf.get_u16():
		var texture_path := _get_string(buf, size)
		if texture_path.is_empty():
			return false
		paths.append(texture_path)
	table.set_paths(paths)
	if buf.get_position() + 2 > size:
		return false
	for _p in buf.get_u16():
		var pose := PoseTrack.new()
		pose.path = _get_string(buf, size)
		if pose.path.is_empty() or buf.get_position() + 10 > size:
			return false
		pose.stride = buf.get_u16()
		var raw_size := buf.get_u32()
		var packed_size := buf.get_u32()
		if pose.stride == 0 or buf.get_position() + packed_size > size:
			return false
		var chunk := buf.get_data(packed_size)
		var raw := (chunk[1] as PackedByteArray).decompress(raw_size, FileAccess.COMPRESSION_ZSTD)
		if raw.size() != raw_size or not _unpack(pose, raw, count):
			return false
		poses.append(pose)
	return true


## deltas over time, one channel after another, so zstd sees long runs of zeros
static func _pack(pose: PoseTrack) -> PackedByteArray:
	var stride := pose.stride
	var count := pose.sample_count()
	var deltas := PackedInt32Array()
	deltas.resize(stride * count)
	for k in stride:
		var previous := 0
		for i in count:
			var value := pose.values[i * stride + k]
			deltas[k * count + i] = value - previous
			previous = value
	return deltas.to_byte_array()


static func _unpack(pose: PoseTrack, raw: PackedByteArray, count: int) -> bool:
	var stride := pose.stride
	if raw.size() != stride * count * 4:
		return false
	var deltas := raw.to_int32_array()
	pose.values.resize(stride * count)
	for k in stride:
		var value := 0
		for i in count:
			value += deltas[k * count + i]
			pose.values[i * stride + k] = value
	return true


static func _put_string(buf: StreamPeerBuffer, text: String) -> void:
	var utf8 := text.to_utf8_buffer()
	buf.put_u16(utf8.size())
	buf.put_data(utf8)


static func _get_string(buf: StreamPeerBuffer, size: int) -> String:
	if buf.get_position() + 2 > size:
		return ""
	var length := buf.get_u16()
	if length > MAX_PATH or buf.get_position() + length > size:
		return ""
	var chunk := buf.get_data(length)
	return (chunk[1] as PackedByteArray).get_string_from_utf8()
