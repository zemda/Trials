class_name SavedRunPrompt
extends Control
## asks before a run that was left would be replaced by a new one

signal continued(run: SavedRun)
signal started_over
signal closed

var _run: SavedRun

@onready var _title: Label = $CenterContainer/VBoxContainer/Title
@onready var _info: Label = $CenterContainer/VBoxContainer/Info
@onready var _continue: Button = $CenterContainer/VBoxContainer/ContinueButton
@onready var _start_over: Button = $CenterContainer/VBoxContainer/StartOverButton
@onready var _back: Button = $CenterContainer/VBoxContainer/BackButton


func _ready() -> void:
	_continue.pressed.connect(func() -> void: continued.emit(_run))
	_start_over.pressed.connect(started_over.emit)
	_back.pressed.connect(_close)
	MenuKeys.attach(self).back_requested.connect(_close)


func ask(run: SavedRun) -> void:
	_run = run
	_title.text = run.title()[0].to_upper() + run.title().substr(1) + " in progress"
	_info.text = run.describe()
	visible = true
	_continue.grab_focus()


func _close() -> void:
	visible = false
	closed.emit()
