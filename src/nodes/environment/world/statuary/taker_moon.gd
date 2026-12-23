class_name TakerMoon
extends Node
## A taker he does not look at: the nearer it is, the brighter the moon lies on its edges and the quicker his heart goes.

## of his heart while a flame keeps it away
const CALM := 0.25
## how bright one is that runs, however far off
const RUNS := 0.5
## per s its edges light up or go out
const FADES := 4.0

## px to him where it begins and where it is at its most
@export var from := 160.0
@export var most := 48.0

var _on_its_floor := false

@onready var _figure: StoneFigure = get_parent()
@onready var _gaze := PlayerGaze.of(self)
@onready var _heart := StoneHeart.of(self)
@onready var _player := GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -18


func _physics_process(delta: float) -> void:
	# a restart frees him while the level is still up
	if not is_instance_valid(_player):
		return
	var body := _player.body_rect()
	var breast := _figure.global_position + StoneFigure.HEART
	var near := clampf(inverse_lerp(from, most, breast.distance_to(body.get_center())), 0.0, 1.0) * _figure.risen
	if _gaze.holds(breast):
		_figure.moon = 0.0
		return
	var bright := maxf(sqrt(near), RUNS if _figure.pace > 0.0 else _figure.moonlit * _figure.risen)
	_figure.moon = move_toward(_figure.moon, bright, FADES * delta)
	# in the air he still is where he jumped off
	if _player.is_on_floor():
		var over := _figure.global_position.y - body.end.y
		_on_its_floor = over > TakerHands.NEAR.x and over < TakerHands.NEAR.y
	if near > 0.0 and _on_its_floor and _heart != null:
		_heart.feel(near * CALM if _figure.is_shone_out() else near, breast)
