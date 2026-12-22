extends "res://tests/fixtures/second_room/secondroom.gd"
## one level of two short acts, a number too high for the first act is a room of the second

## the watch lies in here
const WATCH_ROOM := 40
const ACTS: Array[String] = ["res://tests/fixtures/second_acts/SecondActOne.tscn", "res://tests/fixtures/second_acts/SecondActTwo.tscn"]


func _enter_tree() -> void:
	if LevelCatalog.find(scene_file_path) == null:
		var level := LevelInfo.new()
		level.path = ACTS[0]
		level.acts.append(ACTS[1])
		LevelCatalog.levels.append(level)
	super()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	has_watch = not args.is_empty() and args[0].to_int() > WATCH_ROOM
	super()
	var numbers := get_tree().get_nodes_in_group(RoomNumber.GROUP).map(func(room: RoomNumber) -> int: return room.number)
	if args.is_empty() or args[0].to_int() <= numbers.max() or not GameManager.session.has_next_act(scene_file_path):
		return
	if GameManager.is_loading():
		await GameManager.level_loaded
	GameManager.finish_scene.call_deferred(scene_file_path)
