class_name StepBuffer
extends RefCounted

enum { SAME, STEPS, CHANGES }

const MOST_BYTES := 5
## every so many rows are enough to choose between steps and changes of the step
const SPARSE := 4

var bytes: PackedByteArray

var _at := 0


func _init(from := PackedByteArray()) -> void:
	bytes = from


func written() -> PackedByteArray:
	return bytes.slice(0, _at)


func put(number: int) -> void:
	_make_room(1)
	_put(number)


func put_text(text: String) -> void:
	var utf8 := text.to_utf8_buffer()
	put(utf8.size())
	bytes.resize(_at)
	bytes.append_array(utf8)
	_at = bytes.size()


func put_table(rows: PackedInt32Array, columns: int) -> void:
	_make_room(rows.size() + columns)
	for column in columns:
		_put_column(rows, column, columns)


func take() -> int:
	var number := 0
	var shift := 0
	while bytes[_at] > 127:
		number |= (bytes[_at] & 127) << shift
		shift += 7
		_at += 1
	_at += 1
	return number | bytes[_at - 1] << shift


func take_text() -> String:
	var size := take()
	_at += size
	return bytes.slice(_at - size, _at).get_string_from_utf8()


func take_table(columns: int, count: int) -> PackedInt32Array:
	var rows := PackedInt32Array()
	rows.resize(columns * count)
	for column in columns:
		_take_column(rows, column, columns)
	return rows


func _make_room(numbers: int) -> void:
	bytes.resize(_at + numbers * MOST_BYTES)


func _put(number: int) -> void:
	while number > 127:
		bytes[_at] = number & 127 | 128
		number >>= 7
		_at += 1
	bytes[_at] = number
	_at += 1


func _put_column(rows: PackedInt32Array, column: int, columns: int) -> void:
	var order := _order_of(rows, column, columns)
	var last := rows[column]
	_put(order)
	_put(_folded(last))
	if order == SAME:
		return
	var out := bytes
	var at := _at
	var last_step := 0
	for i in range(column + columns, rows.size(), columns):
		var value := rows[i]
		var step := value - last
		last = value
		var change := step - last_step
		if order == CHANGES:
			last_step = step
		var code := (change << 1) ^ (change >> 63)
		while code > 127:
			out[at] = code & 127 | 128
			code >>= 7
			at += 1
		out[at] = code
		at += 1
	_at = at


func _take_column(rows: PackedInt32Array, column: int, columns: int) -> void:
	var order := take()
	var value := _unfolded(take())
	var step := 0
	var from := bytes
	var at := _at
	rows[column] = value
	for i in range(column + columns, rows.size(), columns):
		if order != SAME:
			var code := from[at]
			at += 1
			if code > 127:
				code &= 127
				var shift := 7
				while from[at] > 127:
					code |= (from[at] & 127) << shift
					shift += 7
					at += 1
				code |= from[at] << shift
				at += 1
			step = _unfolded(code) + (step if order == CHANGES else 0)
			value += step
		rows[i] = value
	_at = at


# small negative numbers have to be small too
static func _folded(number: int) -> int:
	return (number << 1) ^ (number >> 63)


static func _unfolded(code: int) -> int:
	return (code >> 1) ^ -(code & 1)


static func _order_of(rows: PackedInt32Array, column: int, columns: int) -> int:
	var first := column + columns
	while first < rows.size() and rows[first] == rows[column]:
		first += columns
	if first >= rows.size():
		return SAME
	var steps := 0
	var changes := 0
	for i in range(first, rows.size() - columns, columns * SPARSE):
		var step := rows[i] - rows[i - columns]
		steps += absi(step)
		changes += absi(rows[i + columns] - rows[i] - step)
	return CHANGES if changes < steps else STEPS
