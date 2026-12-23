class_name SlidingLand
extends MusicLead

# s of a bar, and where in the piece the feet run
const BAR := 2.4
const GALLOP := 57.6

## px a second
@export var speed := 224.0

var gone := 0.0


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


func _physics_process(delta: float) -> void:
	gone += speed * delta


func place() -> float:
	return fmod(gone / speed, BAR)
