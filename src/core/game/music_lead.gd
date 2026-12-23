class_name MusicLead
extends Node
## what a level has to say about its music

const GROUP := &"music_lead"

## s, the music starts a bar when the level does
@export var bar := 4.0
## stream 1 of a LayeredMusic plays instead of stream 0
@export var second := false
## s of the piece where it takes over, below 0 the piece only falls into step
@export var enters := -1.0

## nothing is heard while it is
var silent := false


static func of(node: Node) -> MusicLead:
	return node.get_tree().get_first_node_in_group(GROUP) as MusicLead


## the music, if this level says anything about it, stops for so many s
static func hush(node: Node, seconds: float) -> void:
	var lead := of(node)
	if lead == null:
		return
	lead.silent = true
	var rest := lead.create_tween()
	rest.tween_interval(seconds)
	rest.tween_callback(func() -> void: lead.silent = false)


func _enter_tree() -> void:
	add_to_group(GROUP)


## s since the bar began
func place() -> float:
	return 0.0
