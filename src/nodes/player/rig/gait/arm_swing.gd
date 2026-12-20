class_name ArmSwing
extends Resource
## Drawn arm shapes a moving figure steps through, a few clear poses instead of a line that changes every tick. A
## shape is the elbow and the hand in cells from the shoulder, forward of it for a figure seen side-on.

## from swung back to swung forward, walking
@export var walk: Array[PackedVector2Array] = []
## from swung back to swung forward, running
@export var run: Array[PackedVector2Array] = []
## hanging at the side of a figure that stands and faces us
@export var still := PackedVector2Array()
## share of the run speed where the arms switch to the run shapes
@export_range(0.0, 1.0) var run_from := 0.6


## swing -1 is furthest back, 1 furthest forward, ratio the share of the run speed
func shape(swing: float, ratio: float) -> PackedVector2Array:
	var shapes := run if ratio >= run_from else walk
	return shapes[roundi((clampf(swing, -1.0, 1.0) + 1.0) * 0.5 * (shapes.size() - 1))]


func rest() -> PackedVector2Array:
	return still
