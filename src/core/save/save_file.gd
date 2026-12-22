class_name SaveFile
extends RefCounted
## one value on disk, there whole or not at all

const TEMP := ".tmp"
const SIZE_BYTES := 4
## what encryption puts in front of the data, which it pads to whole blocks
const HEADER_BYTES := 44
const BLOCK_BYTES := 16


static func write(path: String, value: Variant) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	return replace(path, _store.bind(var_to_bytes(value)))


## save writes beside the file, which gives way only to a complete one
static func replace(path: String, save: Callable) -> bool:
	return save.call(path + TEMP) == OK and DirAccess.rename_absolute(path + TEMP, path) == OK


## the file, or the one that was about to take its place
static func newest(path: String) -> String:
	return path if FileAccess.file_exists(path) else path + TEMP


static func _store(path: String, raw: PackedByteArray) -> Error:
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var file := FileAccess.open_encrypted_with_pass(path, FileAccess.WRITE, BestTimes.KEY)
	if file == null:
		return FileAccess.get_open_error()
	file.store_32(raw.size())
	file.store_buffer(packed)
	file.close()
	# a full disk shows only in the size
	var written := FileAccess.open(path, FileAccess.READ)
	if written == null or written.get_length() < HEADER_BYTES + ceili(float(SIZE_BYTES + packed.size()) / BLOCK_BYTES) * BLOCK_BYTES:
		return ERR_FILE_CANT_WRITE
	return OK


## null when neither the file nor one that was about to replace it can be read
static func read(path: String) -> Variant:
	for candidate: String in [path, path + TEMP]:
		if not FileAccess.file_exists(candidate):
			continue
		var file := FileAccess.open_encrypted_with_pass(candidate, FileAccess.READ, BestTimes.KEY)
		if file == null or file.get_length() <= SIZE_BYTES:
			continue
		var size := file.get_32()
		return bytes_to_var(file.get_buffer(file.get_length() - SIZE_BYTES).decompress(size, FileAccess.COMPRESSION_ZSTD))
	return null
