class_name TurnedDeck
extends WovenDeck
## A step of a set that turns over: it bears from above either way up, and swings a while after the turn.

const SWINGS := 9.0
const CALMS := 5.0

@export var house: TurnedSet

var _since := INF


func _ready() -> void:
	super()
	house.went_back.connect(_right_itself)
	set_process(false)


func _process(delta: float) -> void:
	_since += delta
	if _since > 1.2:
		_since = INF
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if _since < INF:
		draw_set_transform(Vector2(0.0, 9.0 * exp(-CALMS * _since) * cos(SWINGS * _since)))
	super()


func _right_itself() -> void:
	_shape.scale.y = -1.0 if house.is_turned else 1.0
	if house.is_turned:
		_since = 0.0
		set_process(true)
