class_name FogLamp
extends Marker2D

## px behind the play plane
@export var row := 0.0
@export var reach := 300.0
@export var color := Color.WHITE
## how much of it burns over the x of the view, all of it without one
@export var burns: Curve
## it is hers and goes out with her
@export var light: ChapelLight
## share of it that is left when her knees are gone
@export var at_last := 1.0


func shine() -> Color:
	if burns != null:
		return color * burns.sample_baked(DepthPlane.view_center(get_viewport()).x)
	if light == null or light.chapel == null:
		return color
	var gone := light.chapel.count() / float(Chapel.GONE)
	return color * light.stays * (1.0 + 0.5 * light.flare) * lerpf(1.0, at_last, gone)
