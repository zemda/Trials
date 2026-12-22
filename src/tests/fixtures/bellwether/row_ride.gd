extends LevelManager
## the first word after -- is the marker he starts at


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var start := get_node_or_null("Starts/" + args[0]) as Marker2D if not args.is_empty() else null
	if start != null:
		player_start_point.global_position = start.global_position
	super()
