class_name BloodLook
extends FittedArt
## the blood one sees goes further down than the blood that drowns

## px
@export var deeper := 96.0


func fit(extent: Vector2) -> void:
	super(extent)
	size.y += deeper
