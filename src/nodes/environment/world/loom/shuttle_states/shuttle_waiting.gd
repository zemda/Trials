extends TrapState

## where its middle is while it shows itself, only the nose is out of the box
const PEEK := 0.2
const PEEKS := 2
## px a second its nose comes out once the box is lit
const SLIPS := 220.0
const SHIVER := Vector2(0.7, 95.0)

@onready var shuttle: Shuttle = owner

var _lit := false
var _shows := 0
var _nose := 0.0


func _enter() -> void:
	_lit = false
	_nose = Shuttle.RESTS * Shuttle.TILE
	_shows = _ticks_until_lit()
	shuttle.lie_back()


func update(delta: float) -> void:
	shuttle.wait -= 1
	if _shows > 0:
		_peek()
	if not shuttle.is_lit():
		return
	if not _lit:
		_lit = true
		shuttle.cue.say_at(shuttle.to_global(shuttle.middle(0.0)), &"box")
		shuttle.warned.emit(shuttle.from_far)
	_nose = move_toward(_nose, Shuttle.NOSE * Shuttle.TILE, SLIPS * delta)
	shuttle.peek = _nose + sin(shuttle.wait * delta * SHIVER.y) * SHIVER.x


func _peek() -> void:
	var left := _ticks_until_lit()
	var share := 1.0 - left / float(_shows)
	shuttle.peek = lerpf(Shuttle.RESTS, PEEK, absf(sin(PI * PEEKS * share))) * Shuttle.TILE
	# one knock as each peek begins
	if left > 0 and (_shows - 1 - left) % ceili(_shows / float(PEEKS)) == 0:
		shuttle.cue.say(&"home", 0.7)


func _ticks_until_lit() -> int:
	return maxi(shuttle.wait - roundi(shuttle.warn * Engine.physics_ticks_per_second), 0)


func _transition() -> int:
	return states.FLYING if shuttle.wait <= 0 else states.NONE
