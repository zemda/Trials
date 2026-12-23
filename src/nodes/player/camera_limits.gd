class_name CameraLimits
extends RefCounted
## The edges the view keeps to. What a place asks for lies over those of the level, the last one counts, and the view glides from one to the next.

## an edge nobody asks for
const NONE := INF
## px in one tick, or out of the picture as a glide starts: he was put there
const LEAPT := 64.0
const LOST := 192.0

var _camera: PlayerCamera
var _player: Player
var _glide := CameraGlide.new()
## left, top, right and bottom, as the sides of the engine
var _claims: Dictionary[Node, Vector4] = {}
var _free := Vector4.ZERO
var _goal := Vector4.ZERO
var _laid := Vector4.ZERO
var _is_on := false
var _starts := false
var _turn := Callable()
## the engine's own view, which goes on under the limits
var _soft := Vector2.ZERO
var _place := Vector2.ZERO
var _him := Vector2.INF


func _init(camera: PlayerCamera, player: Player) -> void:
	_camera = camera
	_player = player


## to be called every tick he is there
func claim(by: Node, edges: Vector4) -> void:
	if _claims.get(by) == edges:
		return
	catch()
	_claims[by] = edges
	_merge()
	if _camera.has_cut():
		settle()


func drop(by: Node) -> void:
	if not _claims.has(by):
		return
	catch()
	_claims.erase(by)
	_merge()
	if _camera.has_cut():
		settle()


## without a move, he is put somewhere else
func forget(by: Node) -> void:
	_claims.erase(by)


func clear() -> void:
	_claims.clear()


func edge(side: Side) -> float:
	return _goal[side] if _is_on else float(_camera.get_limit(side))


## from the next tick on the view goes softly to wherever it is sent by then, or by `turn`
func catch(turn := Callable()) -> void:
	if turn.is_valid():
		_turn = turn
	if not _is_on:
		_free = _limits()
		_laid = _free
		_goal = _free
		_is_on = true
		_him = Vector2.INF
		_camera.get_tree().physics_frame.connect(_on_tick_start)
	_starts = true


## everything in its place at once
func settle() -> void:
	if not _is_on:
		return
	_starts = false
	_glide.stop()
	_switch()
	_merge()
	_lay(_goal)
	_rest()


func _on_tick_start() -> void:
	if not _camera.can_process() or _player.is_dead:
		return
	var delta := _camera.get_physics_process_delta_time()
	var half := _camera.half_view()
	if _was_put(half):
		_camera.cut()
		return
	var before := _place
	if _starts:
		_start(half)
	_merge()
	_soft += (_camera.next_target() - _soft) * _camera.position_smoothing_speed * delta
	var low := Vector2(_goal.x, _goal.y) + half
	var high := Vector2(_goal.z, _goal.w) - half
	var middle := (low + high) * 0.5
	low = low.min(middle)
	high = high.max(middle)
	var bare := _soft.clamp(low, high)
	_place = (bare + _camera.lead()).clamp(low, high)
	var drift := _camera.drift() if _starts else (_place - before) / delta
	_starts = false
	var held := Vector2i(int(_glide.goes_along(0)), int(_glide.goes_along(1)))
	_glide.step(_place, drift, _player.global_position, _player.velocity, half, delta)
	var ends := _camera.next_target().clamp(low, high)
	for axis in 2:
		# the engine is still beyond the limits and comes in fast
		if held[axis] == 1 and bare[axis] != _soft[axis] and bare[axis] != ends[axis]:
			_glide.wait(axis)
		if held[axis] == 1 and not _glide.goes_along(axis):
			# the engine shows the lead a tick later than the open limits
			_camera.offset[axis] = _place[axis] - bare[axis]
	_lay(_pinned(_goal))
	_rest()


func _was_put(half: Vector2) -> bool:
	var before := _him
	_him = _player.global_position
	if before.is_finite():
		return _him.distance_to(before) > LEAPT
	var away := (_him - _camera.middle()).abs() - half
	return maxf(away.x, away.y) > LOST


func _start(half: Vector2) -> void:
	if _glide.is_going():
		_glide.turn()
	else:
		_soft = _hidden(half)
		_glide.start(_camera.middle(), _camera.drift())
	_camera.offset = Vector2.ZERO
	_lay(_pinned(_goal))
	_switch()


# where the engine's view is on its way, the limits do not tell
func _hidden(half: Vector2) -> Vector2:
	var bare := _camera.middle() - _camera.offset
	for axis in 2:
		if bare[axis] - half[axis] < _laid[axis] + 1.0 or bare[axis] + half[axis] > _laid[axis + 2] - 1.0:
			bare[axis] = _camera.next_target()[axis] - _player.velocity[axis] / _camera.position_smoothing_speed
	return bare


# the engine steps the view in it, so it has to be held by then
func _switch() -> void:
	if _turn.is_valid():
		_turn.call()
		_soft += (_camera.next_target() - _soft) * _camera.position_smoothing_speed * _camera.get_physics_process_delta_time()
	_turn = Callable()


# both limits closer than the view is wide, so the engine takes their middle
func _pinned(edges: Vector4) -> Vector4:
	for axis in 2:
		if _glide.goes_along(axis):
			var both := roundi(_glide.at[axis] * 2.0)
			edges[axis] = floorf(both * 0.5)
			edges[axis + 2] = both - edges[axis]
	return edges


func _merge() -> void:
	# what was written over ours is the level's own
	for side in 4:
		if _camera.get_limit(side as Side) != int(_laid[side]):
			_free[side] = _camera.get_limit(side as Side)
	_laid = _limits()
	_goal = _free
	for edges: Vector4 in _claims.values():
		for side in 4:
			if edges[side] != NONE:
				_goal[side] = edges[side]


func _lay(edges: Vector4) -> void:
	for side in 4:
		_camera.set_limit(side as Side, roundi(edges[side]))
	_laid = _limits()


func _limits() -> Vector4:
	return Vector4(_camera.limit_left, _camera.limit_top, _camera.limit_right, _camera.limit_bottom)


func _rest() -> void:
	if _claims.is_empty() and not _glide.is_going():
		_is_on = false
		_camera.get_tree().physics_frame.disconnect(_on_tick_start)
