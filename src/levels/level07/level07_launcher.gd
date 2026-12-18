extends Node
## Run this scene to play Level 7 alone: its times are not saved or sent to the leaderboard.


func _ready() -> void:
	LeaderboardManager.set_skip_detection(true)
	GameManager.prepare_for_new_game()
	GameManager.load_level.call_deferred("res://levels/level07/Level07.tscn")
