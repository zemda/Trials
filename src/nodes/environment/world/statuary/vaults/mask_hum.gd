class_name MaskHum
extends SoundLoop


func _ready() -> void:
	super()
	get_parent().connect(&"lids_moved", _on_lids_moved)


func _on_lids_moved(open: bool, _glow: float) -> void:
	turn(open)
