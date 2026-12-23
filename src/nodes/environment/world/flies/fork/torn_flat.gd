class_name TornFlat
extends Node2D
## A flat before another way. As he comes near a hand strikes it, it tears, comes down on the boards and breaks there.
## Two pieces of it lean behind the way from then on.

signal torn

@export var hand: BoneHand
## he only has to be in there, px round its place
@export var sees := Rect2(-420.0, -200.0, 420.0, 220.0)
@export var waits := 0.6
@export var gravity := 900.0
## s the pieces take to sink against the wall
@export var leans := 0.5
@export var top: Sprite2D
@export var whole: Sprite2D
## each leans as far as its skew in the scene
@export var pieces: Array[Sprite2D] = []
@export var splinters: CPUParticles2D

var _time := 0.0
var _falls := -1.0

@onready var _size := whole.texture.get_size()
@onready var _top_size := top.texture.get_size()
@onready var _skews := pieces.map(func(piece: Sprite2D) -> float: return piece.skew)


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	hand.struck.connect(_on_struck)
	reset()


func reset() -> void:
	_time = 0.0
	_falls = -1.0
	whole.visible = true
	top.visible = false
	splinters.emitting = false
	for piece in pieces:
		piece.visible = false
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _falls >= 0.0:
		_fall(delta)
		return
	var player := GameManager.get_player()
	if player.is_dead or not sees.has_point(to_local(player.global_position)):
		return
	_time += delta
	if _time > waits and hand.is_resting():
		_time = -INF
		hand.strike(to_global(Vector2(_size.x * 0.5, 0.0)))


func _on_struck(at: Vector2) -> void:
	var here := to_local(at)
	if _falls < 0.0 and here.x > 0.0 and here.x < _size.x:
		_falls = 0.0
		whole.visible = false
		top.visible = true
		for piece in pieces:
			piece.visible = true
		_fall(0.0)
		torn.emit()


func _fall(delta: float) -> void:
	_falls += delta
	var over := maxf(_size.y - gravity * _falls * _falls * 0.5, 0.0)
	var shown := minf(over, _top_size.y)
	top.position.y = -over
	top.region_rect = Rect2(0.0, 0.0, _top_size.x, shown)
	splinters.emitting = over < _top_size.y and over > 0.0
	var leant := smoothstep(0.0, leans, _falls)
	for i in pieces.size():
		pieces[i].skew = _skews[i] * leant
	if over <= 0.0 and leant >= 1.0:
		top.visible = false
		set_physics_process(false)
