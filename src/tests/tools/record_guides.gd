extends Node
## tools/godot.sh --headless --fixed-fps 60 res://tests/tools/record_guides.tscn [-- Level05 ...]


func _ready() -> void:
	get_tree().root.add_child.call_deferred(GuideRecorder.new())
