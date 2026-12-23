class_name WorldLaw
extends Node2D
## the rule a whole level lives by, it says how much time passes for the world in each tick

## 1 runs, 0 stands, -1 goes back
signal flow_changed(flow: int)
## the same for eyes and ears, they miss a stop of a tick or two
signal felt(flow: int)
## ticks of world time, negative when it goes back
signal passed(ticks: int)

const GROUP := &"world_law"
const BLIP := 2

var flow := 0

var _felt := 0
var _still := 0


static func of(node: Node) -> WorldLaw:
	return node.get_tree().get_first_node_in_group(GROUP) as WorldLaw


func _enter_tree() -> void:
	add_to_group(GROUP)
	# the world moves before the player does
	process_physics_priority = -20


func _physics_process(_delta: float) -> void:
	# the level is being left, the next player is not in the tree yet
	if not GameManager.get_player().is_node_ready():
		return
	var ticks := pace()
	if signi(ticks) != flow:
		flow = signi(ticks)
		flow_changed.emit(flow)
	_still = _still + 1 if flow == 0 else 0
	if flow != _felt and (flow != 0 or _still > BLIP):
		_felt = flow
		felt.emit(flow)
	# his body still lies in the rooms that were just put back
	if ticks != 0 and not GameManager.get_player().is_dead:
		passed.emit(ticks)


## ticks of world time this tick is worth
func pace() -> int:
	return 1
