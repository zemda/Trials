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
	var t := GameManager.get_level_time()
	if t < _last_time - 0.0001:
		# the clock was rebased after the scene loaded, so anything recorded earlier belongs to no attempt
		run = GhostRun.new()
		_next_time = 0.0
		if _world_recorder != null and is_instance_valid(_level):
			_world_recorder.setup(_level)
	_last_time = t
	if t >= _next_time:
		sample(t)
		_next_time += 1.0 / SAMPLE_RATE
		if _next_time <= t:
			_next_time = t + 1.0 / SAMPLE_RATE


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
