class_name LooseThing
extends Sprite2D
## Comes down when the set turns over. Its place is where it ends up.

const BOUNCE := 5.0
const BOUNCES_FOR := 0.22

@export var house: TurnedSet
## px it comes down
@export var drop := 760.0
## px/s²
@export var weight := 620.0
@export var waits := 0.0
## radians a second
@export var spins := 3.0
## px to either side, for what is light
@export var flutters := 0.0
## it is seen lying there afterwards
@export var stays := false
## where it lay before, INF is out of sight
@export var lay := Vector2.INF

var _since := INF
var _was_turned := false

@onready var _place := position
@onready var _lies := rotation


func _ready() -> void:
	house.went_back.connect(_on_went_back)
	_was_turned = house.is_turned
	_lie()


func _process(delta: float) -> void:
	_since += delta
	var lands := sqrt(2.0 * drop / weight)
	visible = _since > 0.0 and (stays or _since < lands)
	if _since < lands:
		var fallen := maxf(_since, 0.0)
		position = _place + Vector2(flutters * sin(fallen * 5.0) * (1.0 - fallen / lands), weight * fallen * fallen / 2.0 - drop)
		rotation = _lies - spins * (lands - fallen)
	elif stays and _since < lands + BOUNCES_FOR:
		var share := (_since - lands) / BOUNCES_FOR
		position = _place - Vector2(0.0, BOUNCE * 4.0 * share * (1.0 - share))
		rotation = _lies
	else:
		_lie()


func _on_went_back() -> void:
	if house.is_turned == _was_turned:
		_lie()
		return
	_was_turned = house.is_turned
	if stays and not house.is_turned:
		_lie()
		return
	_since = -waits
	visible = false
	set_process(true)


func _lie() -> void:
	set_process(false)
	visible = stays and (house.is_turned or lay != Vector2.INF)
	position = _place if house.is_turned else lay
	rotation = _lies
