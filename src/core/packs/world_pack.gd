class_name WorldPack
extends Node
## one pack of the web build, on its way from the server into the game

enum State { AHEAD, COMING, WHOLE, THERE, FAILED }

const FOLDER := "/tmp"
## s before it is tried again
const PAUSES: Array[float] = [2.0, 6.0, 15.0]
## s without a single byte until the line counts as dead
const PATIENCE := 20.0
## the most one long frame adds to that, the game stands while its page is hidden
const LONGEST_FRAME := 0.25
const READ_AT_ONCE := 1 << 20
const CHECKED_PER_FRAME := 1 << 19

var state := State.AHEAD
var bytes := 0
var loaded := 0

var _file := ""
var _sum := ""
var _is_over := false


func _init(entry: Dictionary) -> void:
	name = entry.name
	bytes = entry.bytes
	_file = entry.file
	_sum = entry.sha256


func bring() -> void:
	state = State.COMING
	for attempt in PAUSES.size() + 1:
		if attempt > 0:
			await get_tree().create_timer(PAUSES[attempt - 1], true, false, true).timeout
		if await _download(attempt > 0) and await _is_whole():
			state = State.WHOLE
			return
		push_warning("WorldPack: %s did not come whole, attempt %d" % [_file, attempt + 1])
	loaded = 0
	state = State.FAILED


## the engine stands still for a few frames
func mount() -> void:
	state = State.THERE if ProjectSettings.load_resource_pack(_place(), false) else State.FAILED


func _download(is_again: bool) -> bool:
	var request := HTTPRequest.new()
	# the browser sees to it
	request.accept_gzip = false
	request.download_chunk_size = READ_AT_ONCE
	request.download_file = _place()
	add_child(request)
	var answer := [HTTPRequest.RESULT_NO_RESPONSE, 0]
	_is_over = request.request(_address(is_again)) != OK
	request.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		answer.assign([result, code])
		_is_over = true
	)
	var quiet := 0.0
	loaded = 0
	while not _is_over and quiet < PATIENCE:
		await get_tree().process_frame
		var here := mini(request.get_downloaded_bytes(), bytes)
		quiet = quiet + minf(get_process_delta_time(), LONGEST_FRAME) if here == loaded else 0.0
		loaded = here
	request.cancel_request()
	request.queue_free()
	return answer[0] == HTTPRequest.RESULT_SUCCESS and answer[1] == HTTPClient.RESPONSE_OK


# a bad copy may be kept in the browser under the usual address
func _address(is_again: bool) -> String:
	var file := _file + ("?%d" % int(Time.get_unix_time_from_system()) if is_again else "")
	return JavaScriptBridge.eval("new URL('%s', document.baseURI).href" % file)


func _is_whole() -> bool:
	var file := FileAccess.open(_place(), FileAccess.READ)
	if file == null or file.get_length() != bytes:
		return false
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	while file.get_position() < bytes:
		context.update(file.get_buffer(CHECKED_PER_FRAME))
		await get_tree().process_frame
	return context.finish().hex_encode() == _sum


func _place() -> String:
	return FOLDER.path_join(_file)
