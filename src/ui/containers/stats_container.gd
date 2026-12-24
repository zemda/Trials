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
	var half_rows := ceili(LevelCatalog.levels.size() / 2.0)
	var row := 0
	for path in times:
		var half := _first if row < half_rows else _second
		if row % half_rows == 0:
			_add_heading(half)
		_add_row(half, path, times[path])
		row += 1


func _add_heading(half: GridContainer) -> void:
	for text: String in ["", "your\nbest", "clean\nrun"]:
		_add_cell(half, text, &"ColumnHeading")


func _add_row(half: GridContainer, path: String, time: float) -> void:
	var level := LevelCatalog.find(path)
	var title := _add_cell(half, level.title if level != null else path.get_file().get_basename(), &"PageText")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_cell(half, TimeFormat.best(time), &"")
	_add_cell(half, TimeFormat.minutes(level.clean_run if level != null else 0), &"QuietLabel")


func _add_cell(half: GridContainer, text: String, variation: StringName) -> Label:
	var cell := Label.new()
	cell.theme_type_variation = variation
	cell.text = text
	cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cell.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	half.add_child(cell)
	return cell


func _on_reset_pressed() -> void:
	GameManager.reset_best_times()
	_fill()
	back_button.grab_focus()
