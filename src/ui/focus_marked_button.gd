class_name FocusMarkedButton
extends Button

@export var label: String = "":
	set(value):
		label = value
		_refresh()


static func marked(words: String, focused: bool) -> String:
	return "> %s <" % words if focused else "  %s  " % words


func _init() -> void:
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	text = marked(label, has_focus())
