class_name ForegroundSupport
extends ForegroundFade

## From the ceiling down to the ground, every Support in the piece takes it over.
@export var length := 96.0:
	set(value):
		length = value
		area.size.y = value
		if is_node_ready():
			_fit()


func _ready() -> void:
	super()
	_fit()


func _fit() -> void:
	for leg: Support in find_children("*", "Support", true, false):
		leg.length = length
