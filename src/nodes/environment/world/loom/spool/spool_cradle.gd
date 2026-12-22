class_name SpoolCradle
extends Node2D
## A spool leans in it until a thread of his begins here, then it goes the way he went. The next lies ready soon after.

@export var spool: ThreadSpool
## px from here to the end of a thread
@export var reach := 40.0
## seconds it wobbles before it goes
@export var lean := 0.35
## seconds until the next lies in it
@export var again := 1.0
## px/s it leaves with
@export var tip := 50.0

var _tipping := 0.0
var _empty := 0.0
var _way := 1.0

@onready var _lying: LoomSpool = $A
@onready var _other: LoomSpool = $B


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	spool.laid.connect(_on_laid)
	reset()


func _physics_process(delta: float) -> void:
	if _tipping > 0.0:
		_tipping -= delta
		_lying.rotation = sin(_tipping * 40.0) * 0.12
		if _tipping <= 0.0:
			_lying.launch(_lying.global_position, Vector2(_way * tip, 0.0), _way)
			_empty = again
		return
	_empty -= delta
	if _empty <= 0.0:
		var next := _other
		_other = _lying
		_lying = next
		_lying.lie(_seat())
		set_physics_process(false)


func reset() -> void:
	_tipping = 0.0
	_empty = 0.0
	_other.put_away()
	_lying.lie(_seat())
	set_physics_process(false)


func _seat() -> Vector2:
	return global_position + Vector2(-_lying.radius * 0.5, -_lying.radius)


func _on_laid(line: ThreadLine) -> void:
	if _tipping > 0.0 or _empty > 0.0:
		return
	if minf(line.left.distance_to(global_position), line.right.distance_to(global_position)) > reach:
		return
	_way = 1.0 if GameManager.get_player().global_position.x >= global_position.x else -1.0
	_tipping = lean
	set_physics_process(true)
