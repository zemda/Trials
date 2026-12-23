class_name SelfMark
extends BodyMark

@export var old_self: OldSelf

@onready var _full: Sprite2D = $Full


func _ready() -> void:
	old_self.learned.connect(_show)
	_show()


func _show() -> void:
	_full.visible = old_self.part != null
