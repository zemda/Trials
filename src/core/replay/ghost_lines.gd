class_name GhostLines
extends Node2D
## the hook of a recorded player and the chains he swings on, those worked out from where he was

const MAX_GAP := 0.25
## a chain he already hung on when first looked at is unseen while it finds its swing
const WARM_UP := 1.5

var _player: Player
var _ropes: Array[Rope] = []
var _swinging: Dictionary[Rope, GhostRope] = {}
var _held: GhostRope
var _hook: GhostHook
var _hook_track: RecordedTrack
var _grip := RecordedGrip.new()
var _time := -1.0


func _init(player: Player, level: Node) -> void:
	_player = player
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for node in level.get_tree().get_nodes_in_group(Climbable.GROUP):
		var rope := node as Rope
		if rope != null and level.is_ancestor_of(rope):
			_ropes.append(rope)
	_hook = GhostHook.new((player.get_node("GrapplingHook") as GrapplingHook).wrap_mask)
	add_child(_hook)


func show_at(part: RecordingPart, t: float) -> void:
	if part == null or not _is_near_the_view(part.player.place_between(part.sample_at(t))):
		if _time >= 0.0:
			clear()
		return
	var step := 1.0 / Engine.physics_ticks_per_second
	if _time < 0.0 or t < _time or t - _time > MAX_GAP:
		clear()
		_time = part.start + snappedf(maxf(t - step - part.start, 0.0), step)
	while _time + step <= t:
		_time += step
		_step(part, step)
	var fraction := (t - _time) / step
	_hook.show_between(fraction)
	for rope: GhostRope in _swinging.values():
		rope.show_between(fraction)


func clear() -> void:
	_time = -1.0
	_held = null
	_hook.clear()
	for rope: GhostRope in _swinging.values():
		rope.queue_free()
	_swinging.clear()


func _is_near_the_view(place: Vector2) -> bool:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return true
	var away := (place - camera.get_screen_center_position()).abs()
	return away.x < ReplayTrack.REACH.x and away.y < ReplayTrack.REACH.y


func _step(part: RecordingPart, delta: float) -> void:
	if part != _grip.part:
		_hook_track = RecordedHook.in_part(part)
	_grip.turn_to(part, _time, delta)
	_step_hook(delta)
	if not _grip.is_held_in(0):
		_let_go()
	elif _held == null:
		_take(delta)
	else:
		_held.follow(delta)
	for rope: GhostRope in _swinging.values():
		rope.step(delta)
		if rope.is_done():
			_swinging.erase(rope.rope)
			rope.queue_free()


func _step_hook(delta: float) -> void:
	var at := _grip.row_in(0)
	var player := _grip.part.player
	var hand := player.place_between(at) + RigStateCodec.HOOK_OFFSET
	var row := at - _hook_track.first if _hook_track != null else -1.0
	if row < 0.0 or row >= _hook_track.size():
		_hook.step(MotionInput.Hook.NONE, hand, hand, delta)
		return
	var state := RigStateCodec.hook_of(player.figure_at(int(at)))
	if not _hook_track.is_shown_at(int(row)):
		state = MotionInput.Hook.NONE
	_hook.step(state, hand, _hook_track.place_between(row), delta)


func _take(delta: float) -> void:
	var hands := _grip.hands_in(0)
	var rope := GhostRope.hung_from(_ropes, hands, _grip.up_in(0)) if _grip.is_held_in(-1) \
			else GhostRope.nearest(_ropes, _swinging, hands)
	if rope == null:
		return
	if not _swinging.has(rope):
		_swinging[rope] = GhostRope.new(rope, _grip, _player)
		add_child(_swinging[rope])
		if _grip.is_held_in(-1):
			_swinging[rope].hide_for(WARM_UP)
	_held = _swinging[rope]
	_held.take(delta)


func _let_go() -> void:
	if _held != null:
		_held.let_go()
		_held = null
