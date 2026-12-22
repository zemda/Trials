extends MenuPage

@onready var _total: Label = $VBoxContainer/Total
@onready var _first: GridContainer = $VBoxContainer/Times/First
@onready var _second: GridContainer = $VBoxContainer/Times/Second
@onready var _reset_button: Button = $Footer/ResetStatsButton


func _ready() -> void:
	super()
	_reset_button.pressed.connect(_on_reset_pressed)


func open() -> void:
	_fill()
	super()
	back_button.grab_focus()


func _fill() -> void:
	for half: GridContainer in [_first, _second]:
		for child in half.get_children():
			half.remove_child(child)
			child.queue_free()
	_total.text = "Total Time: " + GameManager.total_time().describe()
	var times := GameManager.get_all_level_times()
	times.sort()
	for path in times:
		var level := LevelCatalog.find(path)
		_add_row(level.title if level != null else path.get_file().get_basename(), times[path])


func _add_row(level: String, time: float) -> void:
	var half := _first if _first.get_child_count() < LevelCatalog.levels.size() else _second
	var title := Label.new()
	title.theme_type_variation = &"PageText"
	title.text = level
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	half.add_child(title)
	var best := Label.new()
	best.text = TimeFormat.best(time)
	half.add_child(best)


func _on_reset_pressed() -> void:
	GameManager.reset_best_times()
	_fill()
	back_button.grab_focus()
