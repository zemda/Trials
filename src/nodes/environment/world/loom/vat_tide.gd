class_name VatTide
extends Tide
## dye in one vat: kills only between its walls, stays away until somebody starts it. With start_on_ready the vat is full

## its walls, px from the node
@export var reach := Vector2(0.0, 160.0)
## px, 0 for a vat that is full
@export var rises := 240.0
## px from its surface at rest to the floor of the vat
@export var depth := 0.0


func _ready() -> void:
	stop_height = global_position.y - rises
	super()
	_rect.position.x = reach.x
	_rect.size.x = reach.y - reach.x
	var glow: Sprite2D = $Glow
	glow.position.x = reach.x
	glow.region_rect.size.x = _rect.size.x


func _apply_surface(teleport := false) -> void:
	super(teleport)
	_rect.size.y = _origin_y + depth - _surface - _rect.position.y


func catch() -> void:
	var x := GameManager.get_player().global_position.x - global_position.x
	if x >= reach.x and x <= reach.y:
		super()


func reset() -> void:
	super()
	stop()
	if start_on_ready:
		start()
