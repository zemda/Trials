class_name StilledWater
extends SeenStone
## Water that runs only behind his back, under his look it hangs in the air as it is.

## px it falls until the drops lie another way
const SPLASH := 11.0

## each runs down its own picture, over and over
@export var falls: Array[Sprite2D] = []
## over the bowls, one for each fall
@export var drops: Array[Sprite2D] = []
@export var sound: SoundLoop
## px/s
@export var speed := 150.0

var _pace := PackedFloat32Array()
var _run := PackedFloat32Array()
var _length := 1.0


func _ready() -> void:
	super()
	_pace.resize(falls.size())
	_run.resize(falls.size())
	_length = falls[0].texture.get_height()


func _process(delta: float) -> void:
	super(delta)
	var loudest := 0.0
	for i in falls.size():
		_pace[i] = 0.0 if _gaze.sees(falls[i].global_position) else minf(_pace[i] + delta / Unwatched.WAKE, 1.0)
		if _pace[i] == 0.0:
			continue
		loudest = maxf(loudest, _pace[i])
		_run[i] = fmod(_run[i] + speed * _pace[i] * delta, _length)
		falls[i].region_rect.position.y = _length - _run[i]
		drops[i].flip_h = fmod(_run[i], 2.0 * SPLASH) > SPLASH
	sound.amount = loudest
	sound.turn(loudest > 0.0)
