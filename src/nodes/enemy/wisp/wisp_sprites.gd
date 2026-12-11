extends RefCounted
## The Wisp is drawn from a few rows of characters so no art asset is needed.
## X is white, o is grey, . is empty. The sprite looks right; Sprite2D.flip_h
## turns it around.

const BODY := [
	"..XXXXX..",
	".XXXXXXX.",
	"XXXXXXXXX",
	"XXXX.XX.X",
	"XXXX.XX.X",
	"XXXXXXXXX",
	"XXXXXXXXX",
	"XX.XXX.XX",
	"X..oXo..X",
]
const WING_UP := [
	"X..",
	"XX.",
	"XXX",
	".XX",
]
const WING_DOWN := [
	".XX",
	"XXX",
	"XX.",
	"X..",
]
const TAIL_STREAK := [
	"..X",
	"XXX",
	"..X",
]
const SIZE := Vector2i(15, 11)
const FRAMES := 3 # wings up, wings down, folded back

static var _textures: Array[ImageTexture] = []


static func texture(frame: int = 0) -> ImageTexture:
	if _textures.is_empty():
		for i in FRAMES:
			_textures.append(ImageTexture.create_from_image(_build(i)))
	return _textures[clampi(frame, 0, FRAMES - 1)]


static func _build(frame: int) -> Image:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	_stamp(image, BODY, Vector2i(3, 1))
	match frame:
		0:
			_stamp(image, WING_UP, Vector2i(0, 0))
			_stamp(image, WING_UP, Vector2i(12, 0), true)
		1:
			_stamp(image, WING_DOWN, Vector2i(0, 4))
			_stamp(image, WING_DOWN, Vector2i(12, 4), true)
		_:
			# Wings swept back behind the body, so the shape reads as a streak.
			_stamp(image, TAIL_STREAK, Vector2i(0, 3))
			_stamp(image, TAIL_STREAK, Vector2i(0, 6))
	return image


static func _stamp(image: Image, rows: Array, at: Vector2i, mirror := false) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var color := Color(0.0, 0.0, 0.0, 0.0)
			match row[x]:
				"X":
					color = Color.WHITE
				"o":
					color = Color(0.6, 0.6, 0.65)
			if color.a > 0.0:
				var px := at.x + (row.length() - 1 - x if mirror else x)
				image.set_pixel(px, at.y + y, color)
