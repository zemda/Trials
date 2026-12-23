class_name GiantMouth
extends Node2D
## Where he arrives. Once he stands on the lip the music is gone, the giant breathes out and what he was fed rolls down ahead.

const DOWN_THE_THROAT := preload("res://assets/effects_sounds/maps/statuary/down_throat.wav")
## s until it has rolled out of sight, turns on the way
const ROLLS := 1.7
const TURNS := 2.5
const HOPS := 3.0
## how small it is by then
const FAR := 0.25

## px
@export var lip := Rect2(-128, -64, 256, 66)
## px it rolls from and to
@export var from := Vector2(-30, -13)
@export var to := Vector2(14, -38)

var _rolled := -1.0
var _quiet: MusicLead
var _stone := StoneSkin.new()

@onready var _player := GameManager.get_player()
@onready var _gaze := PlayerGaze.of(self)
@onready var _breath: CPUParticles2D = $Breath
@onready var _sound: SoundCue = $Sound


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_child(_stone)
	_stone.set_pose(StoneSkin.pose_of(self, Vector2(120, -120), 1.0))
	reset()


func _exit_tree() -> void:
	_hush(false)


func reset() -> void:
	_rolled = -1.0
	_stone.hide()
	_breath.emitting = false
	_hush(false)


func _physics_process(_delta: float) -> void:
	var feet := to_local(_player.body_rect().get_center())
	if not lip.has_point(feet):
		_hush(false)
	elif _player.is_on_floor() and not _player.is_dead:
		_hush(true)
		if _rolled < 0.0:
			_swallow()


func _process(delta: float) -> void:
	if not _stone.visible:
		return
	_rolled += delta / ROLLS
	var far := 1.0 - pow(1.0 - minf(_rolled, 1.0), 2.0)
	var hop := absf(sin(_rolled * PI * HOPS)) * 7.0 * (1.0 - far)
	_stone.position = from.lerp(to, far) + Vector2.UP * hop
	_stone.scale = Vector2.ONE * lerpf(1.0, FAR, far)
	_stone.rotation = _rolled * TAU * TURNS * 0.5
	_stone.light(_gaze.eyes(), 1.0 - far, _stone.global_position)
	_stone.visible = _rolled < 1.0


func _swallow() -> void:
	_rolled = 0.0
	_stone.show()
	_breath.restart()
	_sound.say(&"mouth_breath")
	# it rolls on through the dark between the acts
	var roll := AudioStreamPlayer.new()
	roll.stream = DOWN_THE_THROAT
	roll.bus = LevelSound.BUS
	roll.finished.connect(roll.queue_free)
	GameManager.add_child(roll)
	roll.play()


func _hush(on: bool) -> void:
	if on == (_quiet != null):
		return
	if on:
		_quiet = MusicLead.new()
		_quiet.silent = true
		add_child(_quiet)
	else:
		_quiet.queue_free()
		_quiet = null
