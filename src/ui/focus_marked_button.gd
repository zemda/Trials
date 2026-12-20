class_name FocusMarkedButton
extends Button

@export var label: String = "":
	set(value):
		label = value
		_refresh()


func _init() -> void:
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	text = "> %s <" % label if has_focus() else "  %s  " % label
