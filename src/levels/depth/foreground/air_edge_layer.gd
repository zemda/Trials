class_name AirEdgeLayer
extends ViewEdgeLayer
## Front pieces of a world whose time stands while the player does: one that is half gone stays so until he moves or leaves the ground.

## seconds in which they may still come after the level has started
const SETTLES := 1.0

var _law: WorldLaw
var _seen_from := Vector2.INF
var _moves := true
var _settling := SETTLES


func build(context: DepthContext) -> void:
	super(context)
	_law = WorldLaw.of(self)


func _follow_view() -> void:
	var center := view_rect(get_viewport()).get_center()
	_moves = _settling > 0.0 or _law.flow != 0 or not center.is_equal_approx(_seen_from)
	_seen_from = center
	if _law != null:
		_settling -= get_process_delta_time()
	super()


func _shade(i: int, view: Rect2, delta: float) -> void:
	super(i, view, delta if _moves else 0.0)
