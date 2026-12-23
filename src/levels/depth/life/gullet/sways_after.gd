class_name SwaysAfter
extends RollsAfter

@onready var _home := _sheet.transform


func _lean(angle: float) -> void:
	var middle := (get_viewport() as VistaPlane).middle()
	_sheet.transform = Transform2D(angle, middle) * Transform2D(0.0, -middle) * _home
