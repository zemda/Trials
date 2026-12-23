class_name TurnedDeck
extends WovenDeck
## A step of a set that turns over: it bears from above either way up. Its linen falls to the new underside and swings a while.

const SWINGS := 9.0
const CALMS := 5.0
const THICK := 4.0
## px it is flung aside, and how soon that dies down
const FLUNG := 15.0
const SETTLES := 2.0
const SWINGS_FOR := 2.2

@export var house: TurnedSet

var _since := INF

@onready var _cloth: Node2D = $Cloth


func _ready() -> void:
	super()
	house.went_back.connect(_right_itself)
	set_process(false)


func _process(delta: float) -> void:
	_since += delta
	if _since > SWINGS_FOR:
		_since = INF
		set_process(false)
	_hang()


func _right_itself() -> void:
	_shape.scale.y = -1.0 if house.is_turned else 1.0
	_cloth.scale.y = _shape.scale.y
	_since = 0.0 if house.is_turned else INF
	set_process(house.is_turned)
	_hang()


func _hang() -> void:
	_cloth.position = Vector2(0.0, THICK if house.is_turned else 0.0)
	_cloth.rotation = 0.0
	if _since == INF:
		return
	_cloth.position.y += 9.0 * exp(-CALMS * _since) * cos(SWINGS * _since)
	# about where its ropes are tied, far above
	var tied := Vector2(tiles * 8.0, hangs * -_cloth.scale.y)
	var swung := FLUNG / hangs * exp(-SETTLES * _since) * sin(SWINGS * _since + 1.0)
	_cloth.rotation = swung
	_cloth.position += tied - tied.rotated(swung)
