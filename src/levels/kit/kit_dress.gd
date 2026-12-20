class_name KitDress
extends Node

## the kit texture this dresses its targets with
@export var key: StringName
@export var targets: Array[Sprite2D] = []
## darker copies of the targets behind them, sinking into the level like the ground does
@export var depth_plate := false


func _ready() -> void:
	var art := texture(null)
	if art != null:
		for target in targets:
			target.texture = art
	if depth_plate:
		plate(targets)


## the kit's texture for the key, the given classic one when the level has no kit or no such art
func texture(classic: Texture2D) -> Texture2D:
	var kit := MapKit.of(self)
	return classic if kit == null else kit.textures.get(key, classic)


func has_art() -> bool:
	return texture(null) != null


func plate(sources: Array[Sprite2D]) -> void:
	var level := LevelManager.of(self)
	var kit := MapKit.of(self)
	if kit != null and level.depth() != null:
		KitPlate.attach(get_parent(), kit, level.depth(), sources)
