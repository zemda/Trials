class_name FallingFloor
extends Node2D
## Pieces side by side, from the left end of what he walks on. One breaks off a moment after a step on it. Once the set is turned they fall down to him and float for a moment.

@export var house: TurnedSet
@export var piece_scene: PackedScene
@export var pieces := 4
## tiles
@export var piece_length := 3
## seconds from a step on a piece until it breaks off
@export var breaks_after := 0.35
## px the back of a piece falls until it floats, then seconds it bears him
@export var falls := 232.0
@export var floats_for := 1.0


func _ready() -> void:
	for i in pieces:
		var piece: FallingPiece = piece_scene.instantiate()
		piece.row = self
		piece.position.x = i * piece_length * FallingPiece.TILE
		add_child(piece)
