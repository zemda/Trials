class_name LoomMusic
extends MusicLead

const WHOLE := 65.0
const PAIR := 2.5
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
