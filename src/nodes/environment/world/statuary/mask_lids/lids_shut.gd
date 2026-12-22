extends MaskLidsState


func _enter() -> void:
	mask.left += mask.shut_for
	mask.show_lids(false, 0.0)
	mask.closed.emit()


func _transition() -> int:
	return states.STIR if mask.left <= mask.stirs_for else states.NONE
