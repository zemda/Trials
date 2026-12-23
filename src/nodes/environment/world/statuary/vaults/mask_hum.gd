class_name MaskHum
extends SoundLoop
## a mask hums as long as its eyes are open, and a mirror as long as it throws a look back


func _ready() -> void:
	super()
	get_parent().connect(&"lids_moved", _on_lids_moved)


func _on_lids_moved(open: bool, _glow: float) -> void:
	turn(open)
