class_name SlimeRope
extends Rope
## a string of slime with a drop at its end, it holds him but nobody can climb it

const GLOW_WIDTH := 9.0

@onready var _skin: Line2D = $Skin
@onready var _drop: Sprite2D = $Drop


func _draw() -> void:
	var line := PackedVector2Array()
	for point in _shown_points():
		line.append(to_local(point))
	if _reach_glow > 0.0:
		draw_polyline(line, Color(REACH_GLOW, 0.7 * _reach_glow), GLOW_WIDTH)
	_drop.position = line[-1]
	_drop.rotation = (line[-1] - line[-2]).angle() - PI * 0.5
	line.reverse()
	_skin.points = line
