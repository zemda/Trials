class_name Struck
extends Caught
## its pose starts over with every strike of a lightning, `before` is the age of the strike he finds when he comes

## what is drawn lags a tick behind
const LAG := 0.05

@export var bolt: Lightning

var _first := 0.0
## X takes back one strike
var _last := 0.0
var _starts_over := true


func _ready() -> void:
	super()
	_first = -before
	before = 0.0
	add_to_group(LevelManager.RESETS)
	bolt.struck.connect(_on_struck)


## the picture stays as it is until he is back
func reset() -> void:
	_starts_over = true


func _process(delta: float) -> void:
	if _starts_over and not _player.is_dead:
		_starts_over = false
		_began = _first
		_last = _first
	elif _time.seconds < _began - LAG:
		_began = _last
	super(delta)


func _on_struck() -> void:
	_last = _began
	_began = _time.now()
