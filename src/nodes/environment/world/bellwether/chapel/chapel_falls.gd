class_name ChapelFalls
extends ChapelBrush

const PULPIT := preload(ART + "pulpit.svg")
const BELL := preload("res://assets/sprites/world/bell/bell.svg")
const POURS := 3.4
const JETS := 22
const G := 490.0
# long and from one to the next
const STRAND := Vector2(22.0, 31.0)


func torn_off() -> void:
	var since := pose.since_torn()
	_waves(Vector2(pose.at.x + PIVOT.x, HouseRows.eye()), since - 0.8, SPLASH * 1.7)
	if since > POURS:
		return
	_piece(SILL, Rect2(HOLE.x - SILL_AT.x, 0.0, HOLE.y - HOLE.x, SILL.get_height()), -150.0, since, 0.5)
	_piece(PULPIT, Rect2(Vector2.ZERO, PULPIT.get_size()), 6.0, since, -0.8)
	_piece(BELL, Rect2(Vector2.ZERO, BELL.get_size()), -80.0, since, 1.5)
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in JETS:
		var share := (i + 0.5) / JETS
		var late := 0.1 + 0.3 * absf(share - 0.5) + 0.14 * absf(sin(i * 5.1))
		var ends := minf(since - late, 0.72)
		var starts := since - POURS + 0.9 + late
		if ends <= 0.0 or starts >= ends:
			continue
		var x := lerpf(HOLE.x + 3.0, HOLE.y - 3.0, share)
		var top := BELLY + G * maxf(starts, 0.0) * maxf(starts, 0.0)
		var foot := minf(BELLY + G * ends * ends, BED_Y)
		var low := top + fmod(since * (380.0 + 60.0 * sin(i * 2.9)) + i * 17.0, STRAND.y)
		while low < foot:
			var end := minf(low + STRAND.x * (0.6 + 0.4 * absf(sin(i * 3.7 + low))), foot)
			var thin := 1.0 + 1.6 * absf(sin(i * 1.7 + low * 0.05))
			var spread := (low - BELLY) * 0.05 * sin(i * 3.3)
			_canvas.draw_line(_drop_at(x + spread, low), _drop_at(x + spread, end), Color(PLAIN, 0.1 + 0.16 * absf(sin(i * 2.3 + low))), thin)
			low += STRAND.y


func _piece(art: Texture2D, part: Rect2, from: float, since: float, turns: float) -> void:
	var at := from + G * since * since
	if at > BED_Y + 40.0:
		return
	_canvas.draw_set_transform_matrix(Transform2D(turns * since, _seen(Vector3(pose.at.x + PIVOT.x, BED_Y - at, HouseRows.eye()))))
	_canvas.draw_texture_rect_region(art, Rect2(part.size * -0.5, part.size), part, BODY)


func _drop_at(x: float, low: float) -> Vector2:
	return _seen(Vector3(pose.at.x + x, BED_Y - low, HouseRows.eye()))
