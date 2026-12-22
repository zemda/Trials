extends MaskLidsState


func _enter() -> void:
	mask.show_lids(false, Mask.FAINT)
	mask.stirred.emit()


func _transition() -> int:
	return states.OPEN if mask.left <= 0.0 else states.NONE
