class_name VatTide
extends Tide
## dye in one vat: kills only between its walls, stays away until somebody starts it. With start_on_ready the vat is full

## its walls, px from the node
@export var reach := Vector2(0.0, 160.0)
## px, 0 for a vat that is full
@export var rises := 240.0


func _ready() -> void:
	stop_height = global_position.y - rises
	super()
	var water: ColorRect = $Visual
	water.position.x = reach.x
	water.size.x = reach.y - reach.x


func catch() -> void:
	var x := GameManager.get_player().global_position.x - global_position.x
	if x >= reach.x and x <= reach.y:
		super()


func reset() -> void:
	super()
	stop()
	if start_on_ready:
		start()
