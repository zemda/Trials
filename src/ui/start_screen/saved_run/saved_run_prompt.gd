class_name SavedRunPrompt
extends MenuPage
## asks before a run that was left would be replaced by a new one

signal continued(run: SavedRun)
signal started_over

var _run: SavedRun

@onready var _title: Label = $VBoxContainer/Title
@onready var _info: Label = $VBoxContainer/Choices/Info
@onready var _continue: Button = $VBoxContainer/Choices/ContinueButton
@onready var _start_over: Button = $VBoxContainer/Choices/StartOverButton


func _ready() -> void:
	super()
	_continue.pressed.connect(func() -> void: continued.emit(_run))
	_start_over.pressed.connect(started_over.emit)


func ask(run: SavedRun) -> void:
	_run = run
	_title.text = run.title()[0].to_upper() + run.title().substr(1) + " in progress"
	_info.text = run.describe()
	open()
	_continue.grab_focus()
