class_name StoneGrind
extends AudioStreamPlayer2D
## Stone grinds as long as it moves and is still in the tick he turns round, only a knock is left.
## In a level whose sound kit knows this stone it sounds as the kit says.

## px per s below which nothing is heard
const CREEPS := 6.0
## so loud it walks in the music too
const NEAR := 0.12

## tick in which stone last walked near him
static var near_at := -1

## px per s at which it is at its loudest
@export var loudest_at := 116.0
@export var loudness := 0.7
@export_group("Sound kit")
@export var moves := &"scrape"
@export var stands := &"stands"
## px it can be heard over
@export var reach := 1100.0

var _fed := false
var _goes := false

@onready var _knock: AudioStreamPlayer2D = $Knock
@onready var _loop: SoundLoop = $Loop
@onready var _cue: SoundCue = $Cue


func _enter_tree() -> void:
	# after everybody who follows with it, before the level's voices
	process_physics_priority = -10
	var loop: SoundLoop = $Loop
	loop.key = moves
	loop.reach = reach
	($Cue as SoundCue).reach = reach


## whoever is stopped because he is dead does not feed it any more
func _physics_process(_delta: float) -> void:
	if _goes and not _fed:
		_halt()
	_fed = false


func follow(pace: float) -> void:
	_fed = true
	var goes := absf(pace) > CREEPS
	if goes:
		var share := clampf(absf(pace) / loudest_at, 0.2, 1.0)
		volume_linear = loudness * share
		_loop.amount = share
		if _loop.loudness > NEAR:
			near_at = Engine.get_physics_frames()
	if goes == _goes:
		return
	if goes:
		_go()
	else:
		_halt()
		if _is_in_kit():
			_cue.say(stands)
		else:
			_knock.play()


func hush() -> void:
	_halt()
	_knock.stop()


func _go() -> void:
	_goes = true
	if _is_in_kit():
		_loop.turn(true)
	else:
		play(randf() * stream.get_length())


func _halt() -> void:
	_goes = false
	_loop.turn(false)
	stop()


func _is_in_kit() -> bool:
	var sound := LevelSound.of(self)
	return sound != null and not sound.kit.takes(moves).is_empty()
