class_name SavedRunRow
extends VBoxContainer

@onready var button: FocusMarkedButton = $ContinueButton
@onready var _info: Label = $Info


func show_run(run: SavedRun) -> void:
	button.label = "Continue " + run.title()
	_info.text = run.describe()
