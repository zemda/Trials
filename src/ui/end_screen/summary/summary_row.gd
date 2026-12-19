class_name SummaryRow
extends HBoxContainer

@onready var _level: Label = $Level
@onready var _time: Label = $Time
@onready var _best: Label = $Best
@onready var _marker: Label = $Marker
@onready var _icon: Control = $Icon
@onready var _deaths: Label = $Deaths


func show_result(result: RunRecord.LevelResult) -> void:
	var level := LevelCatalog.find(result.path)
	_level.text = level.title if level != null else result.path.get_file().get_basename()
	_time.text = TimeFormat.clock(result.time)
	_best.text = TimeFormat.best(result.best_before)
	_marker.visible = result.beat_best()
	_icon.visible = false
	_deaths.visible = true
	_deaths.text = str(result.deaths)
