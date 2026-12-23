class_name StoneFist
extends UnseenStone
## Fingers over a way. A lamp on its back from outside holds them up, unseen they fall, hold whom they have and let him out where he came from.
## Its place is the end of the floor he comes from.

signal closed

## under his look they sag by px and shake that often a second, as if they were too heavy for it
const SAGS := 3.0
const SAG_TAKES := 0.9
const SHAKES := 20.0

@export var way := Vector2(192.0, 48.0)
## seconds
@export var opens_in := 0.35
@export var shuts_in := 0.16
@export var holds := 1.0
## px per s it brings him back with, and lets him go with
@export var brings_at := 260.0
@export var lets_go := Vector2(-60.0, -90.0)
@export var fingers: AnimatableBody2D

var _shut := 1.0
var _held := 0.0
var _strains := 0.0

@onready var _wall: CollisionShape2D = fingers.get_child(0)
@onready var _bones: Array[Node] = body.get_children()


func _physics_process(delta: float) -> void:
	if _player.is_carried and _held > 0.0:
		_hold(delta)
	super(delta)
	_strain(delta)


func is_asleep() -> bool:
	return false


func seen_at() -> Rect2:
	return Rect2(global_position - Vector2(8.0, way.y), Vector2(16.0, way.y))


func seen_from() -> int:
	return 1


func stir(delta: float) -> float:
	if _shut >= 1.0:
		return 0.0
	_move(delta / shuts_in)
	if _shut >= 1.0:
		closed.emit()
	if _shut >= 1.0 and _inside().has_point(_player.global_position):
		_held = holds
		_player.carry(Vector2.ZERO)
	return way.y / shuts_in


func stand(delta: float) -> void:
	if is_lit and _shut > 0.0:
		_move(-delta / opens_in)


func reset() -> void:
	_held = 0.0
	super()
	_shut = 1.0
	_move(0.0)


func _hold(delta: float) -> void:
	_held -= delta
	if is_lit:
		_held = 0.0
		_player.launch(Vector2.ZERO)
	elif _held <= 0.0:
		_held = delta
		_player.velocity = Vector2(-brings_at, 0.0)
		if _player.global_position.x < global_position.x - 12.0:
			_held = 0.0
			_player.launch(lets_go)


# held up by his look alone
func _strain(delta: float) -> void:
	if not is_lit or _shut >= 1.0:
		body.position.y = 0.0
		return
	_strains += delta
	body.position = Vector2(float(int(_strains * SHAKES) % 2), roundf(SAGS * absf(sin(_strains * PI / SAG_TAKES))))
	dust.emitting = true


func _move(by: float) -> void:
	_shut = clampf(_shut + by, 0.0, 1.0)
	fingers.position.y = -way.y * (1.0 - _shut)
	_bend()
	# he is never pushed, whoever is under it is taken
	_wall.set_deferred(&"disabled", _shut < 1.0)


# each picture bends them by a third of the way more, the tips stay where the wall ends
func _bend() -> void:
	for finger: Sprite2D in _bones:
		var last := finger.vframes - 1
		var row := roundi((1.0 - _shut) * last)
		finger.frame_coords.y = row
		finger.position.y = way.y * row / last


func _inside() -> Rect2:
	return Rect2(global_position + Vector2(0.0, -way.y), way)
