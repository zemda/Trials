class_name LoomPicture
extends Node2D
## One picture of the loom. What hangs in it as a child is there as long as it is woven, its place is the left end of the hem.

@export var texture: Texture2D
## where the strips run, 1 is to the right
@export var ways := PackedInt32Array([1, -1, 1])
## decks that come with the weaving: first yarn, row over the floor, yarns, one per strip
@export var steps: Array[Vector3i] = []
## rows over a floor from where his flight sews the edge above him, with 0 every edge comes whole with its strip
@export var sewn_from := 32
## yarns before the end of a row from where it finishes without him
@export var last_reach := 144.0
## seconds he stands on it before it is wound up
@export var rests := 0.4
## he is woven into it himself
@export var shows_him := false
## the shadow of her leg falls on it when it is done
@export var is_visited := false

var cloth: LoomCloth:
	get:
		return owner as LoomCloth


func turn_on(on: bool) -> void:
	visible = on
	process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
