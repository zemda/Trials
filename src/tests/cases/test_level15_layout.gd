extends "res://tests/cases/test_level_layout.gd"
## The layout checks of every level, for Level 15 alone until it is in the catalog.


func _layouts() -> Array[LevelLayout]:
	return [LevelLayout.read("res://levels/level15/Level15.tscn")]
