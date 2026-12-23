class_name FloodedRoom
extends SwayingRoom
## a room that loses its light with its house, then the water comes up through the floor

const FADES := 0.05
const UNLIT := Color(0.42, 0.52, 0.64)

@export var house: WalkingHouse
@export var lamps: CanvasItem
@export var things: CanvasItem
## as wide as the room, its upper edge is the water
@export var water: CanvasItem

var _lit := 1.0


func _process(delta: float) -> void:
	super(delta)
	_lit = move_toward(_lit, float(not house.blackout), delta / FADES)
	lamps.modulate.a = _lit
	things.modulate = UNLIT.lerp(Color.WHITE, _lit)
	var deep := WalkingHouse.water() - house.deck_height()
	water.visible = deep < house.build.ridge
	water.position.y = deep
