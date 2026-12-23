class_name TakerHands
extends Node2D
## both arms of a figure: near him and unseen for their time they close, whoever stands on its floor is dead

const TILE := 16.0
## rad each arm is off the other when it waits
const OPEN := 0.6
## px over its feet, on its knees and standing
const KNEELING := Vector2(7.0, -25.0)
const STANDING := Vector2(2.0, -40.0)
## px over its feet, who stands between them stands on it
const TOPS := Vector2(24.0, 56.0)
## px over its feet that are its floor, a jump from there included
const NEAR := Vector2(-16.0, 76.0)
## s to open again after a clap
const REOPEN := 0.5
## s before they are shut in which he is gone behind them
const GONE := 0.2

## px to his middle
@export var within := 3.0 * TILE
## s, every glance starts it anew
@export var patience := 1.0
## px over its feet the arms close, its shoulders are higher
@export var height := 40.0
## px between the floors up to which it claps at all, so it can be watched through a grating
@export var hears := 7.0 * TILE

var _near := false
var _held := 0.0
var _side := 1.0

@onready var _figure: StoneFigure = get_parent()
@onready var _gaze := PlayerGaze.of(self)
@onready var _player := GameManager.get_player()
@onready var _upper: Sprite2D = $Upper
@onready var _lower: Sprite2D = $Lower
@onready var _closing: SoundFuse = $Closing
@onready var _sound: SoundCue = $Sound


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -19
	_side = _figure.facing
	_show()


func reset() -> void:
	_near = false
	_held = 0.0
	_side = _figure.facing
	_show()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	# a restart frees him while the level is still up
	if not is_instance_valid(_player):
		return
	var body := _player.body_rect()
	var at := _figure.global_position
	var off := body.get_center().x - at.x
	var rise := absf(body.end.y - at.y)
	var seen := _gaze.holds(at + StoneFigure.HEART)
	if not seen and off != 0.0:
		_side = signf(off)
	var over := at.y - body.end.y
	var near := over > NEAR.x and over < NEAR.y
	# come onto its floor he has the whole second, whatever it counted before
	if near and not _near:
		_held = minf(_held, 0.0)
	_near = near
	var armed := not seen and _figure.is_up() and absf(off) <= within and rise <= hears and not _rides(body) and not _figure.is_shone_out()
	if armed:
		_held += delta
	elif _held != 0.0:
		_held = 0.0
	if _held >= patience:
		_close(body)
	_closing.burn(_held / patience, patience)
	_show()


func _rides(body: Rect2) -> bool:
	var over := _figure.global_position.y - body.end.y
	var beside := absf(body.get_center().x - _figure.global_position.x)
	return _player.is_on_floor() and beside < TILE and over > TOPS.x and over < TOPS.y


func _close(body: Rect2) -> void:
	_held = -REOPEN
	_sound.say(&"clap")
	var arms := Rect2(_figure.global_position - Vector2(within, height), Vector2(within * 2.0, height))
	if arms.intersects(body):
		_player.die()


func _show() -> void:
	var up := _figure.is_up()
	var at := STANDING if up else KNEELING
	position = Vector2(at.x * _side, at.y)
	scale.x = _side
	var apart := OPEN * (1.0 - clampf(_held / patience, 0.0, 1.0)) if _held >= 0.0 else OPEN * (1.0 + _held / REOPEN)
	_upper.rotation = -apart
	_lower.rotation = apart
	var hole := clampf(minf(_held, patience - _held) / GONE - 0.5, 0.0, 1.0)
	_upper.set_instance_shader_parameter(GiantHand.HOLE, hole)
	_lower.set_instance_shader_parameter(GiantHand.HOLE, hole)
