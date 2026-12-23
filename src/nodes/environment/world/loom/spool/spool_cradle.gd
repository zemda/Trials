class_name SpoolCradle
extends Node2D
## A spool leans in it. It wobbles while a thread of his begins here, once that is tied the spool goes the way he went. The next lies ready soon after.

@export var spool: ThreadSpool
## px from here to the end of a thread
@export var reach := 40.0
## seconds until the next lies in it
@export var again := 1.0
## px/s it leaves with
@export var tip := 440.0

var _wobble := 0.0
var _empty := 0.0

@onready var _lying: LoomSpool = $A
@onready var _other: LoomSpool = $B


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_lying.thread = spool
	_other.thread = spool
	spool.laid.connect(_on_laid)
	reset()


func _physics_process(delta: float) -> void:
	if _empty <= 0.0:
		_lean(delta)
		return
	_empty -= delta
	if _empty <= 0.0:
		var next := _other
		_other = _lying
		_lying = next
		_lying.lie(_seat())


func reset() -> void:
	_wobble = 0.0
	_empty = 0.0
	_other.put_away()
	_lying.lie(_seat())


func _lean(delta: float) -> void:
	var line := spool.newest()
	var pulled := line != null and line.way == ThreadLine.Way.LOOSE and _begins_here(line)
	if not pulled and _wobble == 0.0:
		return
	if _wobble == 0.0:
		($Cue as SoundCue).say(&"leans")
	_wobble = _wobble + delta if pulled else 0.0
	_lying.rotation = sin(_wobble * 40.0) * minf(_wobble * 0.3, 0.2)


func _seat() -> Vector2:
	return global_position + Vector2(-_lying.radius * 0.5, -_lying.radius)


func _begins_here(line: ThreadLine) -> bool:
	return minf(line.left.distance_to(global_position), line.right.distance_to(global_position)) <= reach


func _on_laid(line: ThreadLine) -> void:
	if _empty > 0.0 or not _begins_here(line):
		return
	var way := 1.0 if GameManager.get_player().global_position.x >= global_position.x else -1.0
	_lying.launch(_lying.global_position, Vector2(way * tip, 0.0), way)
	_wobble = 0.0
	_empty = again
