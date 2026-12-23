class_name FogLamp
extends Marker2D

## px behind the play plane
@export var row := 0.0
@export var reach := 300.0
@export var color := Color.WHITE
## how much of it burns over the x of the view, all of it without one
@export var burns: Curve
## share of it that is left when the view is up there
@export_range(0.0, 1.0, 0.01) var from_above := 1.0
## y of the view between which it changes
@export var above := Vector2(-45.0, -70.0)
## it is hers and goes out with her
@export var light: ChapelLight
## share of it that is left when her knees are gone
@export var at_last := 1.0


func shine() -> Color:
	if burns != null:
		var view := DepthPlane.view_center(get_viewport())
		return color * burns.sample_baked(view.x) * lerpf(1.0, from_above, smoothstep(above.x, above.y, view.y))
	if light == null or light.chapel == null:
		return color
	var gone := light.chapel.count() / float(Chapel.GONE)
	return color * light.stays * (1.0 + 0.5 * light.flare) * lerpf(1.0, at_last, gone)
