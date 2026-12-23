class_name Prompter
extends Node2D
## The skull in the box before the stage. After some rounds in vain it lifts a card that shows the pose he needs.

@export var stage: TakeStage
## one for every take the cast knows, in their order
@export var cards: Array[Texture2D] = []
## rounds he may try before
@export var patience := 2
## px the card goes up
@export var height := 34.0
@export var lifts_in := 0.35
## he has read it, it does not come again
@export var helps_once := false

var _rounds := 0
var _known := 0
var _up := 0.0
var _has_helped := false

@onready var _card: Sprite2D = $Card


func _ready() -> void:
	stage.cast.round_began.connect(_on_round_began)
	stage.played.connect(_be_quiet)
	stage.began.connect(_on_began)
	_be_quiet()
	_show()


func is_helping() -> bool:
	return _rounds > patience and not stage.is_played and _known > 0 and not _has_helped


func _on_round_began() -> void:
	_rounds += 1
	set_process(true)


func _on_began() -> void:
	if stage.cast.known() == _known:
		return
	_has_helped = _has_helped or helps_once and is_helping()
	_known = stage.cast.known()
	_rounds = 1
	set_process(true)


func _be_quiet() -> void:
	_rounds = 0


func _process(delta: float) -> void:
	_up = move_toward(_up, float(is_helping()), delta / lifts_in)
	_show()
	if _up == float(is_helping()):
		set_process(false)


func _show() -> void:
	_card.visible = _up > 0.0
	_card.position.y = -height * ease(_up, 0.4)
	if _known > 0 and is_helping():
		_card.texture = cards[mini(_known, cards.size()) - 1]
