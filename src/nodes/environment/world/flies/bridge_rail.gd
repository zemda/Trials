class_name BridgeRail
extends Node2D
## A rail along a bridge. The hand that strikes there tears its piece out and takes it along.

const PIECE := 32.0

@export var tiles := 16:
	set(value):
		tiles = value
		if is_node_ready():
			_build()

@onready var _first: Sprite2D = $Piece
@onready var _torn: Sprite2D = $Torn

var _pieces: Array[Sprite2D] = []
var _taker: BoneHand
var _swing := 0.0
var _turn := 0.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_torn.visible = false
	_build()
	set_physics_process(false)
	for hand: BoneHand in get_tree().get_nodes_in_group(BoneHand.HANDS):
		hand.struck.connect(_on_struck.bind(hand))
		hand.rose.connect(_on_rose.bind(hand))
		hand.lifted.connect(_on_lifted.bind(hand))


func reset() -> void:
	for piece in _pieces:
		piece.visible = true
	_let_go()


func _build() -> void:
	for piece in _pieces:
		if piece != _first:
			piece.queue_free()
	_pieces.assign([_first])
	for i in range(1, floori(tiles * 16.0 / PIECE)):
		var piece: Sprite2D = _first.duplicate()
		piece.position.x += PIECE * i
		add_child(piece)
		_pieces.append(piece)


func _on_struck(at: Vector2, hand: BoneHand) -> void:
	var here := to_local(at)
	if absf(here.y) > 24.0:
		return
	var reach := hand.palm * BoneHand.TILE * 0.5
	for piece in _pieces:
		if piece.visible and absf(piece.position.x + PIECE * 0.5 - here.x) < reach:
			piece.visible = false
			_taker = hand


func _on_rose(hand: BoneHand) -> void:
	if hand != _taker:
		return
	_torn.visible = true
	_swing = 0.5
	_turn = 0.0
	_hang()
	_torn.reset_physics_interpolation()
	set_physics_process(true)


func _on_lifted(hand: BoneHand) -> void:
	if hand == _taker:
		_let_go()


func _let_go() -> void:
	_taker = null
	_torn.visible = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_turn += (-_swing * 46.0 - _turn * 1.6) * delta
	_swing += _turn * delta
	_hang()


## out of its fist
func _hang() -> void:
	_torn.global_position = _taker.grip() + Vector2(0.0, 20.0)
	_torn.rotation = 0.35 + _swing
