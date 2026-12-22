class_name LoomBeat
extends PhaseBinding
## The clock of a loom, in seconds. While its floor shifts the two halves of the warp change places with every clack, else both carry.

signal clacked(count: int)

const BOTH := -1
const SOLID := preload("res://assets/sprites/loom/weaver/warp_solid.svg")
const GHOST := preload("res://assets/sprites/loom/weaver/warp_ghost.svg")
const GOING := preload("res://assets/sprites/loom/weaver/warp_going.svg")
const COMING := preload("res://assets/sprites/loom/weaver/warp_coming.svg")
const FLASH := preload("res://assets/sprites/loom/weaver/warp_flash.svg")

@export var every := 1.25
## seconds the coming half is white before it carries
@export var coming := 0.8
## and the going one pale before it drops
@export var going := 0.3

var count := 0
var runs := false
## the first half drops with this clack, 0 never
var shifts_from := 0

var _time := 0.0
var _carries := BOTH
var _blocks: Array[PhaseBlock] = []

@onready var _clack: AudioStreamPlayer = $Clack


func _init() -> void:
	super()
	process_physics_priority = -10
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	register_existing()


func register(block: PhaseBlock) -> void:
	if block in _blocks:
		return
	_blocks.append(block)
	block.set_skin([SOLID, GHOST, COMING, GOING, FLASH, COMING])
	block.apply(block.group, true)


func start() -> void:
	runs = true
	count = 0
	_time = 0.0
	shifts_from = 0
	_carry(BOTH, true)


func stop() -> void:
	runs = false
	shifts_from = 0
	_carry(BOTH, false)


## seconds until that clack
func until(clack: int) -> float:
	return (clack - count) * every - _time


func _physics_process(delta: float) -> void:
	if not runs:
		return
	_time += delta
	# a clack lies on the same tick at every rate
	if _time < every - delta * 0.5:
		if _shifts_on(count + 1):
			_warn(every - _time)
		return
	_time -= every
	count += 1
	if _shifts_on(count):
		_carry(count % 2, false)
	_clack.play()
	clacked.emit(count)


func _shifts_on(clack: int) -> bool:
	return shifts_from > 0 and clack >= shifts_from


func _carry(half: int, instant: bool) -> void:
	_carries = half
	for block in _blocks:
		block.apply(block.group if half == BOTH else half, instant)
		block.set_warn(false)


func _warn(left: float) -> void:
	var next := (count + 1) % 2
	for block in _blocks:
		var comes := block.group == next
		block.set_warn(left <= coming if comes and _carries != BOTH else not comes and left <= going)
