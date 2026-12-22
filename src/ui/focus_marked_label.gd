class_name FocusMarkedLabel
extends Label
## names a row and is marked while one of its widgets has the focus

@export var label: String = "":
	set(value):
		label = value
		_refresh()
@export var widgets: Array[Control] = []
## its look without the focus
@export var resting := &"RowLabel"


func _ready() -> void:
	for widget in widgets:
		_watch(widget)
	_refresh()


func add_widget(widget: Control) -> void:
	widgets.append(widget)
	if is_node_ready():
		_watch(widget)


func _watch(widget: Control) -> void:
	widget.focus_entered.connect(_refresh)
	widget.focus_exited.connect(_refresh)


func _refresh() -> void:
	var focused := widgets.any(func(widget: Control) -> bool: return widget != null and widget.has_focus())
	text = FocusMarkedButton.marked(label, focused)
	theme_type_variation = &"RowLabelLit" if focused else resting
