class_name FlameLight
extends Node
## No stone comes into the light of a flame he has lit as long as he stands in it. It waits at the edge.

const GROUP := &"flame_light"
const FLAGS := &"checkpoints"
## px from a flag down to the floor it stands on, and how far off that floor is still in its light
const POLE := 20.0
const HEIGHT := 48.0

## px to each side of the flag
@export var reach := 72.0

var _flags: Array[Checkpoint] = []
var _at := Vector2.INF

@onready var _player := GameManager.get_player()


static func of(node: Node) -> FlameLight:
	return node.get_tree().get_first_node_in_group(GROUP) as FlameLight


func _enter_tree() -> void:
	add_to_group(GROUP)
	# after his gaze, before the stone
	process_physics_priority = -25


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	if _flags.size() != get_tree().get_node_count_in_group(FLAGS):
		_flags.assign(get_tree().get_nodes_in_group(FLAGS))
	var body := _player.body_rect()
	var feet := Vector2(body.get_center().x, body.end.y)
	_at = Vector2.INF
	for flag in _flags:
		var foot := flag.global_position + Vector2(0.0, POLE)
		if absf(foot.x - feet.x) < reach and absf(foot.y - feet.y) < HEIGHT and flag.is_taken():
			_at = foot
			return


## he stands in one, and that one falls on this floor
func falls_on(floor_y: float) -> bool:
	return absf(_at.y - floor_y) < HEIGHT


## px it is to the edge on the side of x, less than 0 for who stands in it
func to_edge(x: float) -> float:
	return absf(x - _at.x) - reach


func middle() -> float:
	return _at.x
