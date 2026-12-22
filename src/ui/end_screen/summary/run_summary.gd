class_name RunSummary
extends VBoxContainer

const ROW_SCENE := preload("res://ui/end_screen/summary/SummaryRow.tscn")
const COUNT_END := 0.45
const ROWS_START := 0.25
const ROW_STEP := 14

## keyed by the staging animation, 0 hides the table
@export_range(0.0, 1.0) var reveal := 1.0:
	set(value):
		reveal = value
		if is_node_ready():
			_show_reveal()

@export var max_rows := 8

@onready var _total: Label = %Total
@onready var _run_best: Label = %RunBest
@onready var _sum_of_bests: Label = %SumOfBests
@onready var _scroll: ScrollContainer = %RowsScroll
@onready var _rows: VBoxContainer = %Rows
@onready var _footer: Control = %Footer
@onready var _deaths: Label = %Deaths
@onready var _note: Label = %Note

var _total_time := 0.0


func _ready() -> void:
	_scroll.gui_input.connect(_scroll_with_keys)


func show_session(session: RunSession, total: TotalTime) -> void:
	var record := session.record
	_total_time = record.run_time
	for result in record.levels:
		var row: SummaryRow = ROW_SCENE.instantiate()
		_rows.add_child(row)
		row.show_result(result)
	_run_best.visible = session.mode == RunSession.Mode.FULL_RUN
	_run_best.text = _run_best_text(session)
	_run_best.theme_type_variation = &"RecordLabel" if session.ranks_run_time() and record.beat_run_best() else &"Label"
	_sum_of_bests.text = "total " + total.describe()
	_deaths.text = "deaths %d" % record.deaths()
	_note.text = _note_text(session)
	_note.visible = _note.text != ""
	var shown := mini(record.levels.size(), max_rows - int(_note.visible))
	_scroll.custom_minimum_size.y = shown * ROW_STEP - _rows.get_theme_constant(&"separation")
	_show_reveal()


func _run_best_text(session: RunSession) -> String:
	var record := session.record
	if not session.ranks_run_time() or not record.beat_run_best():
		return "best run " + TimeFormat.best(record.run_best_before)
	if record.run_best_before > 0.0:
		return "new best run! was " + TimeFormat.clock(record.run_best_before)
	return "new best run!"


func _note_text(session: RunSession) -> String:
	if not session.is_ranked():
		return "unranked: %s, not saved" % session.unranked_reason()
	if session.mode == RunSession.Mode.SINGLE_LEVEL:
		return "single level, only its time is ranked"
	return ""


func _show_reveal() -> void:
	var counted := clampf(reveal / COUNT_END, 0.0, 1.0)
	_total.text = TimeFormat.clock(_total_time * (1.0 - pow(1.0 - counted, 3.0)))
	_run_best.modulate.a = clampf(counted * 4.0 - 3.0, 0.0, 1.0)
	var rows := _rows.get_children()
	var shown := remap(reveal, ROWS_START, 1.0, 0.0, rows.size() + 1.0)
	for i in rows.size():
		(rows[i] as Control).modulate.a = clampf(shown - i, 0.0, 1.0)
	_footer.modulate.a = clampf(shown - rows.size(), 0.0, 1.0)


func _scroll_with_keys(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed(&"ui_down"):
		step = ROW_STEP
	elif event.is_action_pressed(&"ui_up"):
		step = -ROW_STEP
	elif event.is_action_pressed(&"ui_page_down"):
		step = int(_scroll.size.y)
	elif event.is_action_pressed(&"ui_page_up"):
		step = -int(_scroll.size.y)
	if step == 0:
		return
	var before := _scroll.scroll_vertical
	_scroll.scroll_vertical += step
	if _scroll.scroll_vertical != before:
		_scroll.accept_event()
