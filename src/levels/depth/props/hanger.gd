class_name Hanger
extends Node2D

@export var segment: Texture2D
@export var tip: Texture2D
## the map kit art that replaces the segment, empty keeps the own one
@export var kit_key: StringName
## tint of every piece, darkens kit art for the distance
@export var shade := Color.WHITE
@export var min_segments := 2
@export var max_segments := 5
@export_range(0.0, 0.5) var sway := 0.05
@export var sway_speed := 1.1
@export var push_radius := 36.0
@export_range(0.0, 1.5) var push_strength := 0.7
@export var stiffness := 22.0
@export var damping := 3.5

var _pieces: Array[Sprite2D] = []
var _angle := 0.0
var _spin := 0.0
var _phase := 0.0
var _clock := 0.0
var _player: Node2D


func _ready() -> void:
	var origin: Vector2 = (get_parent() as Node2D).position + position if get_parent() is ForegroundFade else position
	var pick := hash(Vector2i(origin.round()))
	if kit_key != &"":
		segment = MapKit.texture_for(self, kit_key, segment)
	var count := min_segments + pick % (max_segments - min_segments + 1)
	_phase = float(pick % 628) / 100.0
	for i in count:
		var piece := Sprite2D.new()
		piece.texture = tip if tip != null and i == count - 1 else segment
		piece.centered = false
		piece.modulate = shade
		piece.offset = Vector2(-piece.texture.get_width() * 0.5, 0.0)
		add_child(piece)
		_pieces.append(piece)
	_player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	_lay_out()


func _process(delta: float) -> void:
	_clock += delta
	var target := sin(_clock * sway_speed + _phase) * sway
	if is_instance_valid(_player):
		var local := to_local(_player.global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT)
		var reach := _length() + 16.0
		if absf(local.x) < push_radius and local.y > -8.0 and local.y < reach:
			target += signf(local.x) * push_strength * (1.0 - absf(local.x) / push_radius)
	_spin += (target - _angle) * stiffness * delta
	_spin *= exp(-damping * delta)
	_angle += _spin * delta
	_lay_out()


func _length() -> float:
	var total := 0.0
	for piece in _pieces:
		total += piece.texture.get_height()
	return total


func _lay_out() -> void:
	var at := Vector2.ZERO
	var turn := 0.0
	for i in _pieces.size():
		turn += _angle / _pieces.size() * (1.0 + float(i) * 0.5)
		_pieces[i].position = at
		_pieces[i].rotation = turn
		at += Vector2(0.0, _pieces[i].texture.get_height()).rotated(turn)
