class_name FollowingWeaver
extends SmallWeaver
## Climbs onto a thread that begins beside it and follows him. It is heavy: cut down over its plate it lies there.

@export var spool: ThreadSpool
## where it ends up if it falls on it, too heavy for him
@export var plate: SwitchPlate
## px/s
@export var speed := 80.0
## px from here to the end of a thread
@export var reach := 56.0
@export var gravity := 900.0
## seconds home
@export var home_time := 2.0

## it lies on the plate for good
@export_storage var settled := false

var line: ThreadLine


func _ready() -> void:
	add_to_group(SwitchPlate.STONES)
	spool.laid.connect(_on_laid)
	super()


func reset() -> void:
	line = null
	super()
	if settled:
		position += plate.global_position - global_position
		fsm.change_state_to(fsm.states["LIE"])
		reset_physics_interpolation()


## what a plate feels of it
func press_rect() -> Rect2:
	if fsm.current_state.state_name not in [&"FALL", &"LIE"]:
		return Rect2()
	return Rect2(global_position + Vector2(-8.0, -4.0), Vector2(16.0, 6.0))


func over_plate() -> bool:
	return absf(global_position.x - plate.global_position.x) <= plate.tiles * 8.0 \
			and absf(global_position.y - plate.global_position.y) < 12.0


func _may_sleep() -> bool:
	return fsm.current_state.state_name in [&"LURK", &"GONE"]


func _on_laid(laid: ThreadLine) -> void:
	if fsm.current_state.state_name != &"LURK" or laid.is_steep():
		return
	if minf(laid.left.distance_to(global_position), laid.right.distance_to(global_position)) > reach:
		return
	line = laid
	# he may stand out of its sight already
	set_physics_process(player != null)
	fsm.change_state_to(fsm.states["FOLLOW"])
