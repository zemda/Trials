extends TileMapLayer
## ground that turns with the set, the map's own skin does not reach it


func _ready() -> void:
	MapKit.dress_fill(self)
