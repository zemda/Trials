extends LevelManager

const STARTS: Array[float] = [-1.0, 37.0, 82.0, 162.0, 269.0, 292.0, 391.0, 452.0]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var room := clampi(args[0].to_int() if not args.is_empty() else 1, 1, STARTS.size()) - 1
	if room > 0:
		player_start_point.position.x = STARTS[room] * LevelCells.TILE
		abilities |= AbilityCatalog.flag(Heartbeat.ACTION)
	super()
