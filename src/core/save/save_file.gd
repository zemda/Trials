class_name SaveFile
extends RefCounted
## one value on disk, there whole or not at all

const TEMP := ".tmp"
const SIZE_BYTES := 4
## what encryption puts in front of the data, which it pads to whole blocks
const HEADER_BYTES := 44
const BLOCK_BYTES := 16


static func write(path: String, value: Variant) -> bool:
	var raw := var_to_bytes(value)
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var temp := path + TEMP
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open_encrypted_with_pass(temp, FileAccess.WRITE, BestTimes.KEY)
	if file == null:
		return false
	file.store_32(raw.size())
	file.store_buffer(packed)
	file.close()
	# a full disk shows only in the size
	var written := FileAccess.open(temp, FileAccess.READ)
	if written == null or written.get_length() < HEADER_BYTES + ceili(float(SIZE_BYTES + packed.size()) / BLOCK_BYTES) * BLOCK_BYTES:
		return false
	written.close()
	return DirAccess.rename_absolute(temp, path) == OK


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
