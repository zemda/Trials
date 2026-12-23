class_name ChapelHand
extends DrownedHand
## one of the two under her, they clap at whatever hangs there

# px it grows when it does not let go any more, and a second
const GROWS := 24.0
const SPEED := 60.0

# once a knee is gone
var listens := false:
	set(value):
		listens = value
		visible = value
var gallery: ChapelGallery
# s he has hung on the ring, under it they come only to him
var hung := INF

var _usual := 0.0
var _grown := 0.0


func _ready() -> void:
	super()
	_usual = lies


func reset() -> void:
	super()
	lies = _usual
	_grown = 0.0
	reach = 1.0
	_deck.fit(length)


func ring_passes(from: Vector2, was: float, now: float, what: BellWave.Call) -> bool:
	return listens and HouseRows.row == 0.0 and hung >= now / BellWave.SPEED and super(from, was, now, what)


func is_lying() -> bool:
	return _machine.current_state == _machine.state_list[_machine.states.LIES]


# nobody has called it for a while
func call_out() -> void:
	_figure.call_out()


# does not let go any more
func hold() -> void:
	lies = INF


# from the row behind he only sees it
func sweep(was: float) -> void:
	if HouseRows.row != 0.0 or gallery.shelters(GameManager.get_player().body_rect()):
		return
	super(was)


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_lying():
		return
	_deck.carry(HouseRows.row == 0.0)
	if lies == INF and _grown < GROWS:
		_grown = move_toward(_grown, GROWS, SPEED * delta)
		reach = 1.0 + _grown / length
		_deck.fit(length + _grown)
		_deck.position.x = side * (length + _grown) * 0.5
