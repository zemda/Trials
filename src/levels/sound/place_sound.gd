class_name PlaceSound
extends Node2D

const SIDE := 150.0
const SIGHT := 420.0
const LOOKS: Array[Vector2] = [Vector2.UP, Vector2(-0.7, -0.7), Vector2.UP, Vector2(0.7, -0.7)]
# the ground and what carries him
const WORLD_LAYER := 1 | 1 << 10
const LOOK_EVERY := 4
const CHEST := Vector2(0.0, -14.0)
const CHANGE_TIME := 0.8
const FAR := Vector2(160.0, 400.0)
const CARRY := 900.0
# rad/s, two that never meet, and dB for a drift of 1
const DRIFTS: Array[Vector2] = [Vector2(0.31, 0.13), Vector2(0.23, 0.17)]
const SWELLS := 40.0

var _level: LevelSound
var _background: Background
var _outside: SoundKit
var _inside: SoundKit
var _zones: Array[Rect2] = []
var _player: Player
var _beds: Array[AudioStreamPlayer2D] = []
var _room: AudioStreamPlayer2D
var _shown := 0.0
var _time := 0.0
var _playing: SoundKit
var _tick := 0
var _seen := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var _waits: Dictionary[StringName, float] = {}
var _look := PhysicsRayQueryParameters2D.new()
var _dice := RandomNumberGenerator.new()


func _init(level: LevelSound, background: Background) -> void:
	_level = level
	_background = background


func _ready() -> void:
	_player = GameManager.get_player()
	_look.collision_mask = WORLD_LAYER
	_outside = _level.kit
	_inside = _background.zone_theme.sound
	if _inside != null:
		_zones = _background.zones()
	for side: float in [-SIDE, SIDE]:
		_beds.append(_voice(side))
	_room = _voice(0.0)


func _physics_process(delta: float) -> void:
	# a restart frees him before the level goes
	if not is_instance_valid(_player):
		return
	_tick = (_tick + 1) % (LOOK_EVERY * LOOKS.size())
	global_position = _player.global_position
	if _tick % LOOK_EVERY == 0:
		_look_round(floori(_tick / float(LOOK_EVERY)))
		_level.kit = _kit_here()
	_shown = move_toward(_shown, float(_playing == _level.kit), delta / CHANGE_TIME)
	if _shown == 0.0 and _playing != _level.kit:
		_start(_level.kit)
	_time += delta
	_breathe()
	if _level.listens():
		_now_and_then(delta)


func _voice(side: float) -> AudioStreamPlayer2D:
	var voice := AudioStreamPlayer2D.new()
	voice.bus = LevelSound.BUS
	# a browser would unpack the long ones whole
	voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	voice.attenuation = 0.0
	voice.panning_strength = LevelSound.SIDES
	voice.position.x = side
	add_child(voice)
	return voice


func _start(kit: SoundKit) -> void:
	_playing = kit
	var takes := kit.takes(kit.bed)
	for i in _beds.size():
		_play(_beds[i], takes[i % takes.size()] if not takes.is_empty() else null)
	var rooms := kit.takes(kit.room)
	_play(_room, rooms[0] if not rooms.is_empty() else null)
	_waits.clear()


func _play(voice: AudioStreamPlayer2D, stream: AudioStream) -> void:
	voice.stream = stream
	voice.volume_linear = 0.0
	if stream != null:
		voice.play(_dice.randf() * stream.get_length())


func _kit_here() -> SoundKit:
	for zone in _zones:
		if zone.has_point(_player.global_position):
			return _inside
	return _outside


func _look_round(i: int) -> void:
	_look.from = _player.global_position + CHEST
	_look.to = _look.from + LOOKS[i] * SIGHT
	var hit := get_world_2d().direct_space_state.intersect_ray(_look)
	_seen[i] = 1.0 if hit.is_empty() else _look.from.distance_to(hit.position) / SIGHT
	var open := smoothstep(0.2, 0.7, (_seen[0] + _seen[1] + _seen[2] + _seen[3]) * 0.25)
	_level.openness = move_toward(_level.openness, open, 0.06)


func _breathe() -> void:
	var here := _shown * _level.awake
	for i in _beds.size():
		var gust := Breeze.at(global_position.x + _beds[i].position.x) * _level.kit.breath
		var drift := DRIFTS[i] * _time
		_beds[i].pitch_scale = 1.0 + _level.kit.drifts * sin(drift.x)
		gust += _level.kit.drifts * SWELLS * sin(drift.y)
		_beds[i].volume_linear = _playing.gain(_playing.bed) * here * sqrt(_level.openness) * db_to_linear(gust)
	_room.volume_linear = _playing.gain(_playing.room) * here * sqrt(1.0 - _level.openness)


func _now_and_then(delta: float) -> void:
	for key in _level.kit.now_and_then:
		var pause: float = _level.kit.now_and_then[key]
		_waits[key] = _waits.get(key, pause * _dice.randf()) - delta
		if _waits[key] < 0.0:
			_waits[key] = pause * _dice.randf_range(0.5, 1.5)
			var side := Vector2.RIGHT.rotated(_dice.randf_range(-0.4, 0.4)) * (1.0 if _dice.randf() < 0.5 else -1.0)
			_level.play(key, global_position + side * _dice.randf_range(FAR.x, FAR.y), _dice.randf_range(0.5, 1.0), CARRY)
