class_name SwaysAfter
extends RollsAfter
## For a sheet longer than the view, it leans about the point behind the middle of the view.

@onready var _home := _sheet.transform


func _lean(angle: float) -> void:
	var middle := (get_viewport() as VistaPlane).middle()
	_sheet.transform = Transform2D(angle, middle) * Transform2D(0.0, -middle) * _home
