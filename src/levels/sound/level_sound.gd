class_name LevelSound
extends Node2D

const GROUP := &"level_sound"
const BUS := &"SFX"
const SHOTS := 14
const STEADY := 8
const FALLOFF := 1.5
const SIDES := 1.7
const FAINT := 0.05
const REPEAT_TICKS := 3
const SETTLING_TICKS := 12
const TIME_TO_DIE := 0.12
const TIME_TO_WAKE := 0.7
# takes for him who is in a room, where there are any
const INDOORS := "%s_indoors"

var kit: SoundKit
var openness := 1.0
var awake := 0.0
## everything that lasts is still
var hushed := false
var indoors := false

var _age := 0
var _player: Player
var _shots: Array[AudioStreamPlayer2D] = []
var _loudness := PackedFloat32Array()
var _idle: Array[AudioStreamPlayer2D] = []
var _loops: Array[SoundLoop] = []
var _last_take: Dictionary[StringName, int] = {}
var _last_tick: Dictionary[StringName, int] = {}
var _last_shot: Dictionary[StringName, int] = {}
# its own dice, the level's are for the game
var _dice := RandomNumberGenerator.new()


static func spawn(level: Node2D) -> void:
	var background := level.get_node_or_null("Background") as Background
	if background == null or background.map_theme.sound == null:
		return
	var sound := LevelSound.new()
	sound.kit = background.map_theme.sound
	sound.add_child(PlaceSound.new(sound, background))
	level.add_child(sound)


static func of(node: Node) -> LevelSound:
	return node.get_tree().get_first_node_in_group(GROUP) as LevelSound


# vistas live on sheets of their own, far from where they are seen
static func seen_at(thing: Node2D, at: Vector2) -> Vector2:
	var sheet := thing.get_viewport()
	return sheet.in_front(at) if sheet.has_method(&"in_front") else at


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_player = GameManager.get_player()
	_loudness.resize(SHOTS)
	for i in SHOTS:
		_shots.append(new_voice())
	for i in STEADY:
		_idle.append(new_voice())
	# the player's loops stay on the screen from one level to the next
	get_tree().call_group(SoundLoop.GROUP, &"wake")


func _exit_tree() -> void:
	for loop in _loops:
		loop.voice = null


func _physics_process(delta: float) -> void:
	# a restart frees him before the level goes
	if not is_instance_valid(_player):
		return
	_age += 1
	var is_still := _player.is_dead or hushed
	awake = move_toward(awake, 0.0 if is_still else 1.0, delta / (TIME_TO_DIE if is_still else TIME_TO_WAKE))
	for i in range(_loops.size() - 1, -1, -1):
		_carry(_loops[i], delta)


func new_voice() -> AudioStreamPlayer2D:
	var voice := AudioStreamPlayer2D.new()
	voice.bus = BUS
	voice.attenuation = FALLOFF
	voice.panning_strength = SIDES
	add_child(voice)
	return voice


# objects that go back to their places report that too
func listens() -> bool:
	return _age > SETTLING_TICKS and not _player.is_dead and not hushed


func play(key: StringName, at: Vector2, force := 1.0, reach := 640.0, on_ground := false, note := 0.0) -> void:
	var takes := kit.takes(INDOORS % key, on_ground) if indoors else []
	if takes.is_empty():
		takes = kit.takes(key, on_ground)
	var tick := Engine.get_physics_frames()
	var loudness := force * _carried(at, reach)
	if takes.is_empty() or loudness < FAINT:
		return
	if tick - _last_tick.get(key, -REPEAT_TICKS) < REPEAT_TICKS:
		_bring_near(_last_shot[key], at, force * kit.gain(key), reach, loudness)
		return
	var i := _free_shot(loudness)
	if i < 0:
		return
	_last_tick[key] = tick
	_last_shot[key] = i
	_loudness[i] = loudness
	var voice := _shots[i]
	voice.stream = takes[_next_take(key, takes.size())]
	voice.global_position = at
	voice.max_distance = reach
	voice.volume_linear = kit.gain(key) * (force if note > 0.0 else force * _dice.randf_range(0.84, 1.0))
	voice.pitch_scale = note if note > 0.0 else _dice.randf_range(0.95, 1.05)
	voice.play()


func echo(at: Vector2, force: float, reach: float) -> void:
	play(&"tail_open" if openness > 0.5 else &"tail_room", at.lerp(_player.global_position, 0.6), force * kit.answer, reach)


# of many that say the same at once the nearest is heard
func _bring_near(i: int, at: Vector2, force: float, reach: float, loudness: float) -> void:
	if loudness <= _loudness[i]:
		return
	_loudness[i] = loudness
	_shots[i].global_position = at
	_shots[i].max_distance = reach
	_shots[i].volume_linear = force


func join(loop: SoundLoop) -> void:
	if loop not in _loops:
		_loops.append(loop)


func leave(loop: SoundLoop) -> void:
	_loops.erase(loop)
	_take_back(loop)


func _carried(at: Vector2, reach: float) -> float:
	return pow(maxf(1.0 - at.distance_to(_player.global_position) / reach, 0.0), FALLOFF)


func _free_shot(loudness: float) -> int:
	var quietest := 0
	for i in SHOTS:
		if not _shots[i].playing:
			return i
		if _loudness[i] < _loudness[quietest]:
			quietest = i
	return quietest if _loudness[quietest] < loudness else -1


func _next_take(key: StringName, count: int) -> int:
	var last: int = _last_take.get(key, -1)
	var take := _dice.randi_range(0, count - 1) if last < 0 or count == 1 else (last + _dice.randi_range(1, count - 1)) % count
	_last_take[key] = take
	return take


func _carry(loop: SoundLoop, delta: float) -> void:
	var strength := loop.strength(delta) * awake
	var at := loop.nearest_to(_player.global_position)
	loop.loudness = strength * _carried(at, loop.reach)
	if loop.is_asleep():
		leave(loop)
		return
	if loop.voice == null and loop.loudness > FAINT:
		_lend(loop)
	if loop.voice == null:
		return
	loop.voice.global_position = at
	loop.voice.volume_linear = strength * kit.gain(loop.key)
	loop.voice.pitch_scale = loop.pitch()
	if loop.loudness < FAINT * 0.5:
		_take_back(loop)


func _lend(loop: SoundLoop) -> void:
	var takes := kit.takes(loop.key, loop.on_ground)
	if takes.is_empty():
		return
	if _idle.is_empty():
		var quietest: SoundLoop = null
		for other in _loops:
			if other.voice != null and (quietest == null or other.loudness < quietest.loudness):
				quietest = other
		if quietest.loudness > loop.loudness:
			return
		_take_back(quietest)
	loop.voice = _idle.pop_back()
	loop.voice.stream = takes[0]
	loop.voice.max_distance = loop.reach
	loop.voice.volume_linear = 0.0
	loop.voice.play(_dice.randf() * loop.voice.stream.get_length())


func _take_back(loop: SoundLoop) -> void:
	if loop.voice != null:
		loop.voice.stop()
		_idle.append(loop.voice)
		loop.voice = null
