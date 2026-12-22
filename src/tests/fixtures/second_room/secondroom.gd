extends LevelManager
## the first word after -- is the number of the room to start in

## from this room on the player has the dash
const DASH_ROOM := 4

var has_watch := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var first := args[0].to_int() if not args.is_empty() else 0
	for number: RoomNumber in get_tree().get_nodes_in_group(RoomNumber.GROUP):
		if number.number == first:
			player_start_point.global_position = number.global_position
			if first >= DASH_ROOM:
				abilities |= AbilityCatalog.flag(&"dash")
	if has_watch:
		abilities |= AbilityCatalog.flag(SecondBack.ACTION)
	super()
