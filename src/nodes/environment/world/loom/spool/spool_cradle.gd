class_name SpoolCradle
extends Node2D
## A spool leans in it. It wobbles while a thread of his begins here. Once that is tied it rocks its wedge out and goes the way he went, at once if he has already gone on. The next lies ready soon after.

## how far it leans out at each rock, the last one gets the wedge out
const ROCKS: Array[float] = [0.14, 0.24, 0.36]
const CREAKS: Array[float] = [0.5, 0.85, 1.4]
## share of a rock in which it leans out and falls back
const SWINGS := 0.7

@export var spool: ThreadSpool
## px from here to the end of a thread
@export var reach := 40.0
## seconds until the next lies in it
@export var again := 1.0
## px/s it leaves with
@export var tip := 440.0
## the same down a thread too steep to roll on, it breaks at the foot of the ledge then. 0 sends it off like any other
@export var drop := 0.0
## seconds it rocks before it comes
@export var warns := 2.5

var _wobble := 0.0
var _empty := 0.0
## seconds it still rocks, and which rock it is at
var _left := 0.0
var _rock := -1
var _way := 1.0
var _falls := false

@onready var _lying: LoomSpool = $A
@onready var _other: LoomSpool = $B
@onready var _wedge: Sprite2D = $Wedge
@onready var _chips: CPUParticles2D = $Chips
@onready var _jumps: CPUParticles2D = $WedgeJumps
@onready var _bits := get_node_or_null(^"Bits") as CPUParticles2D


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_lying.thread = spool
	_other.thread = spool
	_lying.broke.connect(_on_broke)
	_other.broke.connect(_on_broke)
	spool.laid.connect(_on_laid)
	reset()


func _physics_process(delta: float) -> void:
	if _left > 0.0:
		_warn(delta)
		return
	if _empty <= 0.0:
		_lean(delta)
		return
	_empty -= delta
	if _empty <= 0.0:
		var next := _other
		_other = _lying
		_lying = next
		_lie()


func reset() -> void:
	_wobble = 0.0
	_empty = 0.0
	_left = 0.0
	_other.put_away()
	_lie()


func _lie() -> void:
	_lying.lie(_seat())
	_wedge.show()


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
	if _empty > 0.0 or _left > 0.0 or not _begins_here(line):
		return
	_way = 1.0 if GameManager.get_player().global_position.x >= global_position.x else -1.0
	_falls = drop > 0.0 and line.is_steep() and GameManager.get_player().global_position.y > global_position.y + _lying.radius
	_wobble = 0.0
	_left = warns
	_rock = -1


func _warn(delta: float) -> void:
	_left -= delta
	var line := spool.newest()
	var gone_on := line != null and line.way == ThreadLine.Way.LOOSE and not _begins_here(line)
	if _left <= 0.0 or gone_on:
		_tip()
		return
	var share := (1.0 - _left / warns) * ROCKS.size()
	var rock := int(share)
	if rock != _rock:
		_rock = rock
		($Creak as SoundCue).say(&"creak", CREAKS[rock])
		_chips.amount = 3 + 3 * rock
		_chips.restart()
	var lean := ROCKS[rock] * sin(minf(fposmod(share, 1.0) / SWINGS, 1.0) * PI)
	_lying.rotation = _way * lean
	_lying.global_position = _seat() + Vector2(_way * lean * _lying.radius, 0.0)


func _tip() -> void:
	_left = 0.0
	_wedge.hide()
	_jumps.restart()
	($Creak as SoundCue).say(&"creak", CREAKS.back())
	_lying.launch(_lying.global_position, Vector2(_way * (drop if _falls else tip), 0.0), _way, _falls)
	_empty = again


func _on_broke(at: Vector2) -> void:
	if _bits != null:
		_bits.global_position = at
		_bits.restart()
	($Cue as SoundCue).say_at(at, &"box")
