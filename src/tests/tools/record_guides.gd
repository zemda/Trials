extends Node
## tools/godot.sh --headless --fixed-fps 60 res://tests/tools/record_guides.tscn [-- Level05 ...]
## "-- times" records nothing, takes the clean run times from the guides that are there and marks each course


func _ready() -> void:
	if "times" in OS.get_cmdline_user_args():
		var failed := LevelCatalog.levels.any(func(level: LevelInfo) -> bool: return GuideRecorder.store_level_facts(level) != OK)
		get_tree().quit(1 if failed else 0)
		return
	get_tree().root.add_child.call_deferred(GuideRecorder.new())
