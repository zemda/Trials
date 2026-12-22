class_name SlidTongue
extends Tongue
## a tongue of wet flesh, what is reeled in slides up into the mouth

## px of it that the tip takes
const TIP := 24.0
const SLIDE := &"slide"
const GLOW := 22.0

@onready var _skin: Line2D = $Skin
@onready var _tip: Sprite2D = $Tip


func _draw() -> void:
	var points := _shown_points()
	var line := PackedVector2Array([to_local(points[0])])
	var left := maxf(_shown - TIP, 1.0)
	var way := Vector2.DOWN
	for i in range(1, points.size()):
		var step := to_local(points[i]) - line[-1]
		var length := step.length()
		if length > 0.0:
			way = step / length
		line.append(line[-1] + way * minf(length, left))
		left -= length
		if left <= 0.0:
			break
	if is_held() and _held <= delay:
		var shiver := SHIVER * signf(sin(_held * 90.0))
		for i in range(2, line.size(), 4):
			line[i].x += shiver
	if _reach_glow > 0.0:
		draw_polyline(line, Color(REACH_GLOW, 0.7 * _reach_glow), GLOW)
	_skin.points = line
	_skin.set_instance_shader_parameter(SLIDE, segment_count * segment_spacing - _shown)
	_tip.position = line[-1]
	_tip.rotation = way.angle() - PI * 0.5
