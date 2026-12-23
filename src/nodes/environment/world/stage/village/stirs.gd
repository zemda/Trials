class_name Stirs
extends Node2D
## Hangs from its place and swings in the air he makes when he goes by, nothing else moves it.

const SLOWEST := 60.0

## px around its place in which it feels him, y is how far below it
@export var feels := Vector2(56.0, 200.0)
## degrees it swings when he runs by, a dash gives more
@export var gives := 5.0
## s for one swing
@export var period := 1.6
## s until it hangs still
@export var calms := 1.4
## degrees at which it is heard, what is said then and how fast
@export var loud := 2.5
@export var says := &"sways"
@export var note := 0.0

var _angle := 0.0
var _speed := 0.0
var _is_loud := false
var _sound: SoundCue


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	if not says.is_empty():
		_sound = SoundCue.under(self, 640.0)
		_sound.note = note


func reset() -> void:
	_angle = 0.0
	_speed = 0.0
	_is_loud = false
	rotation = 0.0


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	var away := player.global_position - global_position
	var pace := player.velocity.x
	if absf(away.x) < feels.x and away.y > -16.0 and away.y < feels.y and absf(pace) > SLOWEST:
		_speed -= pace / 220.0 * gives * TAU / period * (1.0 - absf(away.x) / feels.x) * delta * 9.0
	elif absf(_angle) < 0.05 and absf(_speed) < 0.5:
		_is_loud = false
		return
	var stiff := TAU / period
	_speed -= _angle * stiff * stiff * delta
	_speed *= exp(-delta / calms)
	_angle = clampf(_angle + _speed * delta, -gives * 2.5, gives * 2.5)
	rotation = deg_to_rad(_angle)
	if _sound != null and absf(_angle) > loud and not _is_loud:
		_is_loud = true
		_sound.say(says)
