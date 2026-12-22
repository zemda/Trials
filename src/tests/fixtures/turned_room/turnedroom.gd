extends LevelManager
## the first word after -- is the number of the room to start in

const RoomSign := preload("res://tests/fixtures/turned_room/room_sign.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].is_valid_int() and args[0].to_int() > 1:
		_start_in(args[0].to_int())
	super()


# at the flag that stands closest to a sign with this number, in whichever hall it is
func _start_in(room: int) -> void:
	var flags := $Checkpoints.get_children().filter(func(node: Node) -> bool: return node is Checkpoint)
	var closest := INF
	for painted: RoomSign in get_tree().get_nodes_in_group(RoomSign.GROUP):
		for flag: Checkpoint in flags:
			var distance := painted.global_position.distance_to(flag.global_position)
			if painted.number == room and distance < closest:
				closest = distance
				player_start_point.global_position = flag.global_position
