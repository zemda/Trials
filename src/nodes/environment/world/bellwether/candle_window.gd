class_name CandleWindow
extends OnHouse
## somebody still sits behind it and puts out the light when he comes past

const GOES := 0.8
const FLARES := 7.0

var _goes := INF

@onready var _sound: SoundCue = $Sound


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	reset()


func reset() -> void:
	_goes = INF
	modulate.a = 1.0
	set_process(false)


func go_out() -> void:
	_goes = GOES
	_sound.say(&"window_out")
	set_process(true)


func _process(delta: float) -> void:
	_goes = maxf(_goes - delta, 0.0)
	var left := _goes / GOES
	modulate.a = left * (0.7 + 0.3 * cos(left * TAU * FLARES * 0.5))
	set_process(_goes > 0.0)
