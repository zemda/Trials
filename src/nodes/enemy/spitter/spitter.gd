class_name Spitter
extends Enemy

signal died


func shot_down() -> void:
	if not is_queued_for_deletion():
		died.emit()
		queue_free()
