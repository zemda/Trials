class_name SettingsPanel
extends MarginContainer

## puts what GameOptions holds into the game
func apply_saved() -> void:
	pass


## shows what GameOptions holds in the widgets
func show_saved() -> void:
	pass


## puts the focus on the first widget that takes it
func focus_first() -> void:
	for control: Control in find_children("*", "Control", true, false):
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			control.grab_focus()
			return


## writes the widgets into GameOptions and puts it into the game
func save() -> void:
	pass
