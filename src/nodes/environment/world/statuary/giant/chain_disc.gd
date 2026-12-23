class_name ChainDisc
extends Node2D
## A disc of the chain on his breast. The other arm pulls at the chain when he turns his back on it, then a disc behind him
## breaks loose, lands on the hand and rolls at him. In his look it stands and is stone, in the air too, and while he is
## over it the hand cannot shut. Its place is its middle.

signal landed
signal broke

enum { HANGS, FALLS, ROLLS, GONE }

const QUIVER := 1.0
const FALL_MARGIN := 64.0
## px beside it and over it
const PROPS := Vector2(12.0, 96.0)
## how lit it stays behind his back once it is loose
const GLINTS := 0.5

## the hand it hangs over and the one that pulls
@export var over: GiantHand
@export var pulls: GiantHand
## while that one is loose this one holds
@export var after: ChainDisc
@export var radius := 16.0
## px he may be below it
@export var deep := 224.0
## s behind his back until it breaks loose, and until it rolls on
@export var holds_on := 0.12
@export var stirs := 0.15
@export var gravity := 980.0
@export var fastest := 600.0
@export var rolls := 76.0
@export var pushes := 200.0
@export var shake := 3.0

var _state := HANGS
var _gaze: PlayerGaze
var _player: Player
var _left := 0.0
var _speed := 0.0
var _look := 1.0
var _deepest := INF

@onready var _home := position
@onready var _art: Sprite2D = $Art
@onready var _hazard: Area2D = $HazardArea
@onready var _layer := _hazard.collision_layer
@onready var _solid: CollisionShape2D = $Stone/Shape
@onready var _crumbs: CPUParticles2D = $Crumbs
@onready var _rubble: CPUParticles2D = $Rubble
@onready var _grind: StoneGrind = $Grind


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	# after the hands
	process_physics_priority = -19


func _ready() -> void:
	set_process(false)
	_gaze = PlayerGaze.of(self)
	_player = GameManager.get_player()
	var level := get_tree().current_scene as LevelManager
	if level != null:
		_deepest = level.respawn_height + FALL_MARGIN
	reset()


func _physics_process(delta: float) -> void:
	var seen := _gaze.holds(global_position)
	match _state:
		HANGS:
			_hang(seen, delta)
		FALLS:
			_fall(seen, delta)
		ROLLS:
			_roll(seen, delta)


func _process(delta: float) -> void:
	var least := 0.0 if _state == HANGS else GLINTS
	_look = move_toward(_look, 1.0 if _gaze.sees(global_position) else least, delta / SeenStone.FADE)
	_art.set_instance_shader_parameter(GiantHand.LOOK, _look)
	_art.set_instance_shader_parameter(GiantHand.EYES, _gaze.eyes())


func reset() -> void:
	position = _home
	_art.rotation = 0.0
	_speed = 0.0
	_left = holds_on
	_go(HANGS)
	reset_physics_interpolation()


func is_loose() -> bool:
	return _state == FALLS or _state == ROLLS or after != null and after.is_loose()


func _hang(seen: bool, delta: float) -> void:
	var loosens := not seen and not _gaze.sees(pulls.wrist_point()) and _is_under() and not (after != null and after.is_loose())
	_left = _left - delta if loosens else holds_on
	_crumbs.emitting = loosens
	_art.position.x = 0.0
	if loosens:
		_art.position.x = QUIVER if Engine.get_physics_frames() % 4 < 2 else -QUIVER
	if _left <= 0.0:
		_go(FALLS)


func _fall(seen: bool, delta: float) -> void:
	_deadly(not seen)
	_harden(seen)
	if seen:
		return
	_speed = minf(_speed + gravity * delta, fastest)
	position.y += _speed * delta
	if _is_over_hand() and global_position.y + radius > over.top():
		_speed = 0.0
		_left = stirs
		_go(ROLLS)
		_player.camera.shake(shake, 0.2)
		landed.emit()
	elif global_position.y > _deepest:
		_go(GONE)


func _roll(seen: bool, delta: float) -> void:
	global_position.y = over.top() - radius
	over.propped = seen and _is_over_it()
	if over.shut == 1.0:
		_break()
		return
	_left = stirs if seen or not over.holds(_player) else _left - delta
	if _left > 0.0:
		_speed = 0.0
	else:
		var way := signf(_player.global_position.x - global_position.x)
		_speed = move_toward(_speed, way * rolls, pushes * delta)
		position.x += _speed * delta
		_art.rotation += _speed * delta / radius
	_deadly(_speed != 0.0)
	_grind.follow(absf(_speed))
	if not _is_over_hand():
		_speed = 0.0
		_go(FALLS)


func _is_under() -> bool:
	var deeper := _player.body_rect().position.y - global_position.y - radius
	return deeper > 0.0 and deeper < deep and over.holds(_player)


func _is_over_it() -> bool:
	var feet := Vector2(_player.global_position.x, _player.body_rect().end.y) - global_position
	return absf(feet.x) < radius + PROPS.x and feet.y < 0.0 and feet.y > -PROPS.y


func _is_over_hand() -> bool:
	var line := over.floor_line()
	return absf(line.get_center().x - global_position.x) < line.size.x * 0.5 + radius * 0.5


func _break() -> void:
	_rubble.restart()
	_player.camera.shake(shake, 0.3)
	_go(GONE)
	broke.emit()


func _go(state: int) -> void:
	_state = state
	over.propped = false
	_art.visible = state != GONE
	_art.position.x = 0.0
	_crumbs.emitting = false
	_grind.hush()
	_deadly(false)
	_harden(state == ROLLS)
	set_physics_process(state != GONE)


func _deadly(on: bool) -> void:
	_hazard.set_deferred(&"collision_layer", _layer if on else 0)


func _harden(on: bool) -> void:
	_solid.set_deferred(&"disabled", not on)
