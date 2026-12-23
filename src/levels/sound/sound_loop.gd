class_name SoundLoop
extends VisibleOnScreenNotifier2D
## sounds as long as what makes it, on a voice the level lends while it can be heard

const GROUP := &"sound_loops"
const EASE_TIME := 0.12
const STIR_TICKS := 5
const HALF_VIEW := 200.0

@export var key: StringName
@export var on := true
## px it can be heard over
@export var reach := 640.0
## px/s of its own at which it is loudest, 0 for what sounds at rest too
@export var full_speed := 0.0
## px to both sides over which it is as near as can be, for what is wide
@export var spread := Vector2.ZERO
@export var on_ground := false
## silent in the tick it is turned off, it does not die away
@export var cuts := false

var amount := 1.0
var voice: AudioStreamPlayer2D
var loudness := 0.0

var _strength := 0.0
var _stirred := 0
var _before := Vector2.ZERO


func _init() -> void:
	add_to_group(GROUP)
	screen_entered.connect(wake)
	screen_exited.connect(_leave)


func _ready() -> void:
	rect = Rect2(-spread, spread * 2.0).grow(maxf(reach - HALF_VIEW, 16.0))


func _exit_tree() -> void:
	_leave()


func turn(to: bool) -> void:
	if to != on:
		on = to
		wake()


func stir() -> void:
	_stirred = STIR_TICKS
	wake()


func wake() -> void:
	var sound := LevelSound.of(self)
	if sound != null and is_on_screen() and not is_asleep():
		sound.join(self)


func is_asleep() -> bool:
	return not on and _stirred == 0 and _strength == 0.0


func strength(delta: float) -> float:
	var goal := amount if on or _stirred > 0 else 0.0
	_stirred = maxi(_stirred - 1, 0)
	if full_speed > 0.0:
		goal *= minf(global_position.distance_to(_before) / delta / full_speed, 1.0)
		_before = global_position
	_strength = 0.0 if cuts and goal == 0.0 else move_toward(_strength, goal, delta / EASE_TIME)
	return _strength


func pitch() -> float:
	return lerpf(0.8, 1.0, _strength)


func nearest_to(ear: Vector2) -> Vector2:
	var place := LevelSound.seen_at(self, global_position)
	return place if spread == Vector2.ZERO else ear.clamp(place - spread, place + spread)


func _leave() -> void:
	var sound := LevelSound.of(self)
	if sound != null:
		sound.leave(self)
