class_name MenuPage
extends Control
## stands in the calm column beside the world

signal back_pressed

const FADE := 0.2

var keys: MenuKeys

@onready var back_button: FocusMarkedButton = $Footer/BackButton


func _ready() -> void:
	keys = MenuKeys.attach(self)
	keys.back_requested.connect(close)
	back_button.pressed.connect(close)


func open() -> void:
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)


func close() -> void:
	visible = false
	back_pressed.emit()
