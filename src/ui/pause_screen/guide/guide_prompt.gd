class_name GuidePrompt
extends Label

const DEATHS := 3
const SHOWN_FOR := 4.0

var _origin := Vector2.INF
var _deaths := 0


func _ready() -> void:
	modulate.a = 0.0
	GameManager.level_started.connect(_on_level_started)


func _on_level_started() -> void:
	_origin = Vector2.INF
	_deaths = 0
	var player := GameManager.get_player()
	if not player.player_death.is_connected(_on_player_death):
		player.player_death.connect(_on_player_death)


func _on_player_death() -> void:
	var level := get_tree().get_first_node_in_group("level_manager") as LevelManager
	if level == null or level.is_completed():
		return
	var origin := Guide.respawn_point(level)
	_deaths = _deaths + 1 if origin == _origin else 1
	_origin = origin
	if _deaths == DEATHS and Guide.leg_for(level) != null:
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 1.0, 0.3)
		tween.tween_interval(SHOWN_FOR)
		tween.tween_property(self, "modulate:a", 0.0, 0.6)
