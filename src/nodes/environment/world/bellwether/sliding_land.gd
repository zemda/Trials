class_name SlidingLand
extends MusicLead

# s of a bar, and where in the piece the feet run
const BAR := 2.4
const GALLOP := 57.6

## px a second
@export var speed := 224.0
## once he stands on this house it slows down and stands, seconds
@export var stops_on: WalkingHouse
@export var slows := 2.4

var gone := 0.0

var _time := 0.0
var _stops := false

@onready var _full := speed


static func find(from: Node) -> SlidingLand:
	for node in from.get_tree().get_nodes_in_group(LevelManager.STANDS_STILL):
		if node is SlidingLand:
			return node
	return null


func _init() -> void:
	# before what lies on it and the houses
	process_physics_priority = -12
	bar = BAR
	enters = GALLOP
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(LevelManager.RESETS)


func reset() -> void:
	_stops = false
	speed = _full


func _physics_process(delta: float) -> void:
	_time += delta
	_stops = _stops or (stops_on != null and WalkingHouse.mount() == stops_on)
	if _stops:
		speed = move_toward(speed, 0.0, _full / slows * delta)
	gone += speed * delta


func place() -> float:
	return fmod(_time, BAR)
