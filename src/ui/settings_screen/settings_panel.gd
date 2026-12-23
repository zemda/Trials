class_name SettingsPanel
extends MarginContainer

func apply_saved() -> void:
	pass


func show_saved() -> void:
	pass


func focus_first() -> void:
	for control: Control in find_children("*", "Control", true, false):
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			control.grab_focus()
			return


func save() -> void:
	pass
