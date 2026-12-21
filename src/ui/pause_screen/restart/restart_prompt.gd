class_name RestartPrompt
extends Control
## asks before the run being played is thrown away

signal confirmed
signal closed

@onready var _title: Label = $CenterContainer/VBoxContainer/Title
@onready var _info: Label = $CenterContainer/VBoxContainer/Info
@onready var _back: Button = $CenterContainer/VBoxContainer/BackButton
@onready var _restart: Button = $CenterContainer/VBoxContainer/RestartButton


func _ready() -> void:
	_back.pressed.connect(_close)
	_restart.pressed.connect(confirmed.emit)
	MenuKeys.attach(self).back_requested.connect(_close)


func ask(session: RunSession) -> void:
	_title.text = "Restart the full run?" if session.mode == RunSession.Mode.FULL_RUN else "Restart the level?"
	_info.text = "%s   deaths %d" % [TimeFormat.clock(session.clock.time), session.record.total_deaths()]
	visible = true
	_back.grab_focus()


func _close() -> void:
	visible = false
	closed.emit()
