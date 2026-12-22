class_name RecordingPart
extends RefCounted

## goes up with every change to what is packed, other versions are thrown away
const VERSION := 1

enum Header { VERSION = 0, START = 1, INTERVAL = 9, SAMPLES = 13, BODY_SIZE = 15, SIZE = 19 }

var start := 0.0
var interval := 0.0
var samples := 0
var names := NameTable.new()
var player := RecordedPlayer.new()
var tracks: Array[RecordedTrack] = []


func end() -> float:
	return start + (samples - 1) * interval


func sample_at(time: float) -> float:
	return clampf((time - start) / interval, 0.0, samples - 1)


func pack() -> PackedByteArray:
	var paths := PackedStringArray()
	for track in tracks:
		paths.append(track.path)
	var body := StepBuffer.new()
	body.put_text("\n".join(paths))
	body.put_text("\n".join(names.names))
	body.put_table(player.rows, player.columns)
	for track in tracks:
		body.put(track.first)
		body.put(track.columns)
		body.put(track.size())
		body.put_table(track.rows, track.columns)
	var raw := body.written()
	var bytes := PackedByteArray()
	bytes.resize(Header.SIZE)
	bytes[Header.VERSION] = VERSION
	bytes.encode_double(Header.START, start)
	bytes.encode_float(Header.INTERVAL, interval)
	bytes.encode_u16(Header.SAMPLES, samples)
	bytes.encode_u32(Header.BODY_SIZE, raw.size())
	return bytes + raw.compress(FileAccess.COMPRESSION_ZSTD)


static func unpack(bytes: PackedByteArray, only_player := false) -> RecordingPart:
	if not is_readable(bytes):
		return null
	var part := RecordingPart.new()
	part.start = start_of(bytes)
	part.interval = bytes.decode_float(Header.INTERVAL)
	part.samples = bytes.decode_u16(Header.SAMPLES)
	var body := _body_of(bytes)
	var paths := _lines(body.take_text())
	part.names.names = _lines(body.take_text())
	part.player.rows = body.take_table(part.player.columns, part.samples)
	if only_player:
		return part
	for path in paths:
		var track := RecordedTrack.new()
		track.path = path
		track.first = body.take()
		track.columns = body.take()
		track.rows = body.take_table(track.columns, body.take())
		part.tracks.append(track)
	return part


static func is_readable(bytes: PackedByteArray) -> bool:
	return bytes.size() > Header.SIZE and bytes[Header.VERSION] == VERSION


static func start_of(bytes: PackedByteArray) -> float:
	return bytes.decode_double(Header.START)


static func end_of(bytes: PackedByteArray) -> float:
	return start_of(bytes) + (bytes.decode_u16(Header.SAMPLES) - 1) * bytes.decode_float(Header.INTERVAL)


static func paths_in(bytes: PackedByteArray) -> PackedStringArray:
	return _lines(_body_of(bytes).take_text())


static func _body_of(bytes: PackedByteArray) -> StepBuffer:
	var packed := bytes.slice(Header.SIZE)
	return StepBuffer.new(packed.decompress(bytes.decode_u32(Header.BODY_SIZE), FileAccess.COMPRESSION_ZSTD))


static func _lines(text: String) -> PackedStringArray:
	return text.split("\n", false)
