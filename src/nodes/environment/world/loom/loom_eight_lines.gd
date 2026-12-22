class_name LoomEightLines
extends Node2D
## who made him, eight thin legs behind him

@export var thread := Color(0.9, 0.88, 0.84)

var _share := 0.0


func rise(share: float) -> void:
	if share == _share:
		return
	_share = share
	queue_redraw()


func _draw() -> void:
	if _share == 0.0:
		return
	var body := Vector2(0.0, -34.0)
	for i in 8:
		var side := -1.0 if i < 4 else 1.0
		var out := 14.0 + 15.0 * (i % 4)
		var knee := body + Vector2(side * out, -46.0 + 9.0 * (i % 4))
		var foot := Vector2(side * (out * 1.9 + 8.0), 3.0)
		var first := minf(_share * 2.0, 1.0)
		draw_line(body, body.lerp(knee, first), thread, 1.0)
		if _share > 0.5:
			draw_line(knee, knee.lerp(foot, _share * 2.0 - 1.0), thread, 1.0)
