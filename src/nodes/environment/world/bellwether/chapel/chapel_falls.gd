class_name ChapelFalls
extends ChapelBrush

const PULPIT := preload(ART + "pulpit.svg")
const BELL := preload("res://assets/sprites/world/bell/bell.svg")
const POURS := 3.4
# s from the hole to the lake
const WET := 0.9
const G := 980.0
const WATER_ART := preload(ART + "pour.svg")
const WATER_ENDS := preload(ART + "pour_end.svg")
const SPRAY := preload(ART + "spray.svg")
const SPRAY_FOOT := Vector2(88.0, 78.0)
const RATE := 230.0
# of each strand: from the left of the hole, where in its picture, how wide, how late
const STRANDS: Array[Vector4] = [Vector4(5.0, 0.0, 54.0, 0.08), Vector4(-3.0, 56.0, 24.0, 0.34), Vector4(15.0, 82.0, 32.0, 0.0), Vector4(44.0, 116.0, 22.0, 0.2)]
# the last to come is the first to go
const THINS := 1.6


func torn_off() -> void:
	var since := pose.since_torn()
	_waves(Vector2(pose.at.x + PIVOT.x, HouseRows.eye()), since - 0.8, SPLASH * 1.7)
	if since > POURS:
		return
	_piece(SILL, Rect2(HOLE.x - SILL_AT.x, 0.0, HOLE.y - HOLE.x, SILL.get_height()), -150.0, since, 0.5)
	_piece(PULPIT, Rect2(Vector2.ZERO, PULPIT.get_size()), 6.0, since, -0.8)
	_piece(BELL, Rect2(Vector2.ZERO, BELL.get_size()), -80.0, since, 1.5)
	_canvas.draw_set_transform_matrix(Transform2D(0.0, _seen(Vector3(pose.at.x + HOLE.x, BED_Y - WATER, HouseRows.eye()))))
	for strand in STRANDS:
		Pour.draw(_canvas, WATER_ART, Vector2(strand.x, 0.0), Vector2(strand.z, BED_Y - WATER), G, since - strand.w, since - (POURS - WET - strand.w * THINS), RATE, BODY, strand.y, WATER_ENDS)
	var hits := since - WET
	if hits > 0.0 and since < POURS - 0.3:
		var beat := int(since * 13.0)
		_canvas.draw_set_transform_matrix(Transform2D(0.0, Vector2((1.0 - beat % 2 * 2.0), 0.86 + 0.2 * absf(sin(beat * 2.3))), 0.0, _seen(Vector3(pose.at.x + PIVOT.x, 0.0, HouseRows.eye()))))
		_canvas.draw_texture(SPRAY, -SPRAY_FOOT, Color(BODY, minf(hits * 5.0, 1.0) * smoothstep(POURS - 0.3, POURS - 1.1, since)))


func _piece(art: Texture2D, part: Rect2, from: float, since: float, turns: float) -> void:
	var at := from + G * 0.5 * since * since
	if at > BED_Y + 40.0:
		return
	_canvas.draw_set_transform_matrix(Transform2D(turns * since, _seen(Vector3(pose.at.x + PIVOT.x, BED_Y - at, HouseRows.eye()))))
	_canvas.draw_texture_rect_region(art, Rect2(part.size * -0.5, part.size), part, BODY)
