extends MaskLidsState


func _enter() -> void:
	mask.left += mask.open_for
	mask.show_lids(true, 1.0)
	mask.opened.emit()


func _transition() -> int:
	return states.SHUT if mask.open_for > 0.0 and mask.left <= 0.0 else states.NONE
