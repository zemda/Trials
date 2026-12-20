extends Control

@onready var levels_grid = $PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/LevelsGrid
@onready var best_run_label = $PanelContainer/MarginContainer/VBoxContainer/BestRunLabel
@onready var back_button = $PanelContainer/MarginContainer/VBoxContainer/HBoxContainer/BackButton
@onready var reset_stats_button = $PanelContainer/MarginContainer/VBoxContainer/HBoxContainer/ResetStatsButton

signal back_pressed


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	MenuKeys.attach(self).back_requested.connect(_on_back_pressed)
	reset_stats_button.pressed.connect(_on_reset_stats_pressed)


func update_stats() -> void:
	back_button.grab_focus()
	for i in range(levels_grid.get_child_count()):
		levels_grid.get_child(i).queue_free()
	
	best_run_label.text = "Best Run Time: " + format_time(GameManager.get_best_run_time())
	
	var times := GameManager.get_all_level_times()
	for key in times:
		var level := LevelCatalog.find(key)
		_add_stats_entry(level.title if level != null else key.get_file().get_basename(), times[key])


func _add_stats_entry(level_name: String, time: float) -> void:
	var name_label = Label.new()
	name_label.text = level_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var time_label = Label.new()
	time_label.text = format_time(time)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	levels_grid.add_child(name_label)
	levels_grid.add_child(time_label)


func format_time(time_seconds: float) -> String:
	if time_seconds <= 0:
		return "--:--:--"
		
	var minutes = floor(time_seconds / 60)
	var seconds = fmod(time_seconds, 60)
	var milliseconds = fmod(time_seconds * 100, 100)
	
	return "%02d:%02d.%02d" % [minutes, seconds, milliseconds]


func _on_back_pressed() -> void:
	emit_signal("back_pressed")


func _on_reset_stats_pressed() -> void:
	GameManager.reset_best_times()
	update_stats()
	
