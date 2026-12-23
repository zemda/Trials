class_name BloodLook
extends FittedArt

## px
@export var deeper := 96.0


func fit(extent: Vector2) -> void:
	super(extent)
	size.y += deeper
