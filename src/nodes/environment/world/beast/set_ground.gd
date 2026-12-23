extends TileMapLayer
## ground that turns with the set, the map's own skin does not reach it

## tiles after which every skin comes round: its picture starts anew in each quadrant
const ROUND := 64


func _ready() -> void:
	add_to_group(FloorEdge.MOVED_TILES)
	rendering_quadrant_size = ROUND
	MapKit.dress_fill(self)
