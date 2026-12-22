class_name LaneMark
extends LandingMark
## the lane between the two ends of a falling window, and the outline on the ground if it will lie there

## how much narrower than the window the outline is, in px on either side, so whoever stands in it is safe
@export var inset := 20.0

var _home := Vector2.ZERO


func _ready() -> void:
	_home = (get_parent() as Node2D).global_position
	super()


func fit(extent: Vector2) -> void:
	_half = extent / 2.0


func _place() -> void:
	var window := _piece as Topple
	var foot := window.foot * WreckPiece.TILE
	var swing := window.angle_at(window.clock.ticks)
	global_transform = Transform2D(0.0, _home)
	reset_physics_interpolation()
	_dashes.clear()
	for end: float in [-_half.x, _half.x]:
		var arm := Vector2(end, 0.0) - foot
		var dashes := ceili(absf(swing) * arm.length() / DASH / 2.0)
		for dash in dashes:
			_dashes.append(foot + arm.rotated(swing * dash / dashes))
			_dashes.append(foot + arm.rotated(swing * (dash + 0.5) / dashes))
	visible = not _dashes.is_empty()
	queue_redraw()


func _draw() -> void:
	draw_multiline(_dashes, path_color, 1.0)
	if _piece.ending == WreckPiece.Ending.REST:
		var outline := _half - Vector2(inset, 0.0)
		draw_rect(Rect2(-outline, 2.0 * outline).grow(-0.5), color, false, 1.0)
