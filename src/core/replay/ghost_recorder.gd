class_name GhostRecorder
extends Node
## Samples the player's pose at a fixed rate of level time while a level runs.
## Deaths are included: the clock keeps running, so the run stays in sync.

const SAMPLE_RATE: float = 30.0

var run: GhostRun = GhostRun.new()
var _player: Player
var _sprite: AnimatedSprite2D
var _next_time: float = 0.0
var _last_time: float = 0.0
var _recording: bool = true


func setup(player: Player) -> void:
	_player = player
	_sprite = player.get_node_or_null("AnimatedSprite2D")


func _physics_process(_delta: float) -> void:
	if not _recording or _player == null or not is_instance_valid(_player):
		return
	var t := GameManager.get_level_time()
	if t < _last_time - 0.0001:
		# The clock restarted (the level clock is rebased after the scene is
		# loaded), so anything recorded before that belongs to no attempt.
		run = GhostRun.new()
		_next_time = 0.0
	_last_time = t
	if t >= _next_time:
		_sample(t)
		# Advance on a fixed grid so the rate does not drift with frame quantisation.
		_next_time += 1.0 / SAMPLE_RATE
		if _next_time <= t:
			_next_time = t + 1.0 / SAMPLE_RATE


func _sample(t: float) -> void:
	var anim := _sprite.animation as String if _sprite else ""
	var flip := _sprite.flip_h if _sprite else false
	var shown := _player.visible and not _player.is_dead
	run.add_sample(t, _player.global_position, anim, flip, shown)


## Ends the recording with a final sample at the completion time and returns the run.
func finish(level_time: float) -> GhostRun:
	if _recording and _player != null and is_instance_valid(_player):
		_sample(level_time)
	_recording = false
	run.level_time = level_time
	return run
