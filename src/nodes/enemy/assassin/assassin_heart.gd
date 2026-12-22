class_name AssassinHeart
extends RefCounted
## it beats by itself and swells until it bursts

const PICTURES: PackedInt32Array = [AssassinBody.Part.HEART, AssassinBody.Part.HEART_SWOLLEN, AssassinBody.Part.HEART_SWOLLEN + 1,
		AssassinBody.Part.HEART_SWOLLEN + 2]
## seconds after a beat in which it is large
const FIRST := 0.1
const SECOND := Vector2(0.2, 0.28)
## a heart that beats faster has no second one
const RACES := 2.4
## beats a second: asleep, carried, and hunting from far to near
const CALM := 0.62
const CARRIED := 1.5
const HUNTS := Vector2(1.9, 5.0)
## how far he is when it begins to race, and when it can no more (px)
const NEAR := Vector2(320.0, 40.0)
## half of it with its dark line (px)
const WIDE := 6.0
const HIGH := 5.0

var _figure: CreatureFigure
var _beats := CALM
var _phase := 0.0
var _size := 0
var _worn := -1


func _init(figure: CreatureFigure) -> void:
	_figure = figure


func start(phase: float) -> void:
	_phase = phase
	_size = 0
	_wear(0)


func race(now: CreatureInput, distance: float) -> void:
	_size = 0
	match now.state:
		&"CHASING":
			var near := clampf(inverse_lerp(NEAR.x, NEAR.y, distance), 0.0, 1.0)
			_beats = lerpf(HUNTS.x, HUNTS.y, near * near)
			_size = int(near > 0.9)
		&"WANDER":
			_beats = CARRIED
		_:
			_beats = CALM


## true in the tick of a beat
func step(delta: float) -> bool:
	_phase += _beats * delta
	var beat := _phase >= 1.0
	if beat:
		_figure.light.flare()
	_phase = fposmod(_phase, 1.0)
	var after := _phase / _beats
	var large := after < FIRST or _beats < RACES and after > SECOND.x and after < SECOND.y
	_wear(mini(_size + int(large), PICTURES.size() - 1))
	return beat


## 0 is how it always is, from the second on it cracks
func swell(size: int) -> void:
	_wear(mini(size, PICTURES.size() - 1))


## from its middle to its corner
func half() -> Vector2:
	return Vector2(WIDE + maxi(_worn, 0), HIGH + maxi(_worn, 0))


func burst() -> void:
	_worn = -1
	_figure.wear(AssassinBody.Part.HEART, AssassinBody.Part.FLASH)


func _wear(picture: int) -> void:
	if picture != _worn:
		_worn = picture
		_figure.wear(AssassinBody.Part.HEART, PICTURES[picture])
