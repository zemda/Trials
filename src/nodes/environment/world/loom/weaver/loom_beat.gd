class_name LoomBeat
extends PhaseBinding
## The clock of a loom, in seconds. While its floor shifts the two halves of the warp change places with every clack, else both carry.

signal clacked(count: int)
## it will not run again
signal fell_silent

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
var is_spent := false
## the first half drops with this clack, 0 never
var shifts_from := 0

var _time := 0.0
var _carries := BOTH
var _blocks: Array[PhaseBlock] = []

@onready var _voice: LoomVoice = $Voice


func _init() -> void:
	super()
	process_physics_priority = -10
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(OnTheClack.CLOCK)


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


func stop(for_good := false) -> void:
	runs = false
	shifts_from = 0
	_carry(BOTH, false)
	if for_good and not is_spent:
		is_spent = true
		fell_silent.emit()


## seconds until that clack
func until(clack: int) -> float:
	return (clack - count) * every - _time


func is_shifting() -> bool:
	return runs and shifts_from > 0


## x of the field next to that place which is floor from that clack on, until the next one
func nearest_that_carries(clack: int, from: float, middle: float, within: float) -> float:
	var half := clack % 2 if _shifts_on(clack) else shifts_from % 2
	var best := INF
	var found := from
	for block in _blocks:
		var x := block.global_position.x
		if block.group == half and absf(x - middle) < within and absf(x - from) < best:
			best = absf(x - from)
			found = x
	return found


func _physics_process(delta: float) -> void:
	_voice.run(count * every + _time if runs else -1.0, delta)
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
	_voice.strike(count % 2)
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
