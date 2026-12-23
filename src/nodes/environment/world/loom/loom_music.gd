class_name LoomMusic
extends MusicLead
## The piece is written along this loom: it begins with it, stays on its pairs of clacks and leaves when it stands still.

## s of the piece
const WHOLE := 65.0
## s of two clacks, on the first the shuttle flies to the right
const PAIR := 2.5
## s the loom stands before the music believes it, a death stops it for less
const GRACE := 0.25

var _seconds := -1.0
var _stood := GRACE


func _init() -> void:
	bar = WHOLE
	second = true


func follow(seconds: float, delta: float) -> void:
	_stood = 0.0 if seconds >= 0.0 else _stood + delta
	second = _stood >= GRACE
	_seconds = seconds
	if seconds > PAIR:
		bar = PAIR


func place() -> float:
	return fmod(maxf(_seconds, 0.0), bar)
