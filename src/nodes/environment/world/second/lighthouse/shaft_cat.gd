class_name ShaftCat
extends ShipCat
## the cat where the way goes up and turns: what counts is not what lies to the right of him, but how far he is from the seats


func _physics_process(_delta: float) -> void:
	if not _player.is_node_ready():
		return
	if _starts_over and not _player.is_dead:
		_starts_over = false
		_sit_before_him()
	else:
		_be_there_already()
	if _passed == 0:
		return
	_leapt = clampi(_leapt + _passed, _until[_found], _until[_goal])
	_passed = 0
	while _goal > _found and _leapt <= _until[_goal - 1]:
		_goal -= 1
	if _sits() and _is_overtaken():
		_go_on()
	_show()


func _on_flow_changed(flow: int) -> void:
	if flow > 0 and _sits() and (_off(_goal) < WAITS or _is_overtaken()):
		_go_on()


## it waits in the beat whose entry is the nearest
func _sit_before_him() -> void:
	if _seats.is_empty():
		_measure()
	var nearest := INF
	var seat := 0
	for i in _seats.size():
		var entry := _seats[i].get_parent().get_node(^"Entry") as Marker2D
		var off := entry.global_position.distance_to(_player.global_position)
		if off < nearest:
			nearest = off
			seat = i
	_sit_on(seat)


## once he has gone past and lost sight of it, it takes a way of its own
func _be_there_already() -> void:
	var reach := get_viewport_rect().size * 0.5 / _player.camera.zoom + Vector2(PICTURE, PICTURE)
	var view := Rect2(_player.camera.get_screen_center_position() - reach, reach * 2.0)
	if view.has_point(global_position):
		return
	var ahead := _player.global_position - global_position
	for seat in range(_goal + 1, _seats.size()):
		var spot := _seats[seat].global_position
		if _seats[seat].is_first and not view.has_point(spot) and ahead.dot(spot - global_position) > 0.0:
			_sit_on(seat)
			return


func _is_overtaken() -> bool:
	return _goal + 1 < _seats.size() and _off(_goal + 1) < _seats[_goal].global_position.distance_to(_seats[_goal + 1].global_position) - HURRIES


func _off(seat: int) -> float:
	return _seats[seat].global_position.distance_to(_player.global_position)
