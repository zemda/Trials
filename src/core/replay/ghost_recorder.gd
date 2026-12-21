class_name GhostRecorder
extends Node

const SAMPLE_RATE: float = 30.0

var run: GhostRun = GhostRun.new()
var _player: Player
var _sprite: AnimatedSprite2D
var _level: Node
var _world_recorder: WorldTrackRecorder
var _next_time: float = 0.0
var _last_time: float = 0.0
var _recording: bool = true
var _taken: int = 0


func setup(player: Player, level: Node = null) -> void:
	_player = player
	_sprite = player.get_node_or_null("AnimatedSprite2D")
	_level = level
	if _level != null:
		_world_recorder = WorldTrackRecorder.new()
		_world_recorder.setup(_level)
	else:
		_world_recorder = null


func has_world_recorder() -> bool:
	return _world_recorder != null


func _physics_process(_delta: float) -> void:
	if not _recording or _player == null or not is_instance_valid(_player):
		return
	_follow_the_clock()
	var t := _last_time
	if t >= _next_time:
		sample(t)
		_next_time += 1.0 / SAMPLE_RATE
		if _next_time <= t:
			_next_time = t + 1.0 / SAMPLE_RATE


func _follow_the_clock() -> void:
	var t := GameManager.get_level_time()
	if t < _last_time - 0.0001:
		# the clock was rebased after the scene loaded, so anything recorded earlier belongs to no attempt
		run = GhostRun.new()
		_taken = 0
		_next_time = 0.0
		if _world_recorder != null and is_instance_valid(_level):
			_world_recorder.setup(_level)
	_last_time = t


func untaken() -> int:
	return run.sample_count() - _taken


## what was recorded since the last call, empty when that is nothing
func take_samples() -> Dictionary:
	_follow_the_clock()
	if untaken() == 0:
		return {}
	var samples := {"player": run.samples_from(_taken)}
	if _world_recorder != null:
		samples.world = _world_recorder.samples_from(_taken)
	_taken = run.sample_count()
	return samples


## goes on with a recording made on another day, with the world in it only if it was there before
func resume(parts: Array[Dictionary], level: Node) -> void:
	_last_time = GameManager.get_level_time()
	_next_time = _last_time
	if parts.is_empty():
		return
	run = GhostRun.new()
	_world_recorder = null
	if parts[0].has("world"):
		_world_recorder = WorldTrackRecorder.new()
		_world_recorder.setup(level)
	for part in parts:
		run.add_samples(part.player)
		if _world_recorder != null:
			_world_recorder.add_samples(part.world)
	_taken = run.sample_count()
	_vanish()


# the player left here and comes back at the checkpoint
func _vanish() -> void:
	var last := run.sample_count() - 1
	var t := minf(run.times[last] + 1.0 / SAMPLE_RATE, _last_time)
	run.add_sample(t, run.positions[last], run.anim_at(last), run.flip_at(last), false, run.rig_state_at(last))
	if _world_recorder != null:
		_world_recorder.hold()


func sample(t: float) -> void:
	var anim := _sprite.animation as String if _sprite else ""
	var flip := _sprite.flip_h if _sprite else false
	var shown := _player.visible and not _player.is_dead
	run.add_sample(t, _player.global_position, anim, flip, shown, RigStateCodec.pack_player(_player))
	if _world_recorder != null:
		_world_recorder.sample()


func finish(level_time: float) -> GhostRun:
	if _recording and _player != null and is_instance_valid(_player):
		sample(level_time)
	_recording = false
	run.level_time = level_time
	if _world_recorder != null:
		run.world = _world_recorder.finish()
	return run
