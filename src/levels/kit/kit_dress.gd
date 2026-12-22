class_name KitDress
extends Node

## the kit texture this dresses its targets with
@export var key: StringName
@export var targets: Array[Sprite2D] = []
## px of one picture when the art holds several side by side and the place picks one, zero for a single picture
@export var cell := Vector2i.ZERO
## darker copies of the targets behind them, sinking into the level like the ground does
@export var depth_plate := false


func _ready() -> void:
	var art := texture(null)
	if art != null:
		for target in targets:
			if cell == Vector2i.ZERO:
				target.texture = art
			else:
				_show_variant(target, art)
	if depth_plate:
		_plate(targets, art != null)


## the kit's texture for the key, the given classic one when the level has no kit or no such art
func texture(classic: Texture2D) -> Texture2D:
	var kit := MapKit.of(self)
	return classic if kit == null else kit.textures.get(key, classic)


func has_art() -> bool:
	return texture(null) != null


# a second row holds the pictures lit from the other side, for what hangs or points to the left
func _show_variant(target: Sprite2D, art: Texture2D) -> void:
	var variants := Vector2i(art.get_size()) / cell
	var place := Vector2i(target.global_position.round())
	var turned := Vector2.LEFT.rotated(target.global_rotation).dot(Vector2.ONE) > 0.0
	target.scale *= target.texture.get_size() / Vector2(cell)
	target.texture = art
	target.region_enabled = true
	target.region_rect = Rect2(Vector2i(hash(place) % variants.x, mini(int(turned), variants.y - 1)) * cell, cell)


func plate(sources: Array[Sprite2D]) -> void:
	_plate(sources, false)


func _plate(sources: Array[Sprite2D], own_art: bool) -> void:
	var level := LevelManager.of(self)
	var kit := MapKit.of(self)
	if kit != null and level.depth() != null:
		KitPlate.attach(get_parent(), kit.art_shade if own_art else kit.plate_tint, level.depth(), sources)
