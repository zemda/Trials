class_name WeaverShrug
extends Node
## A thread that does not hold her does not stay: a free leg goes to it, she arches, it flies up and snaps.

## seconds until she arches, and until it snaps
@export var arches_at := 0.22
@export var snaps_at := 0.38
## px/s she goes up with, and the thread
@export var arches := 260.0
@export var flings := 620.0
## radians per second her head goes over with
@export var jolts := 2.6

## it is busy with that thread
var leg: WeaverLeg

var _line: ThreadLine
var _time := 0.0
var _arched := false

@onready var _weaver: Weaver = owner


func _ready() -> void:
	add_to_group(LevelManager.STANDS_STILL)
	set_physics_process(false)


func throw_off(line: ThreadLine) -> void:
	let_go()
	_line = line
	_time = 0.0
	_arched = false
	var busy := _weaver.striker
	leg = _weaver.nearest_leg(_weaver.to_local(line.point_at(0.5)), busy)
	if leg == busy:
		leg = null
	if leg != null:
		leg.reach(_weaver.to_local(line.point_at(0.5 + 0.12 * signf(leg.hip.x))), 5.0, 0.8)
	set_physics_process(true)


func let_go() -> void:
	set_physics_process(false)
	_line = null
	if leg != null:
		leg.go_home()
		leg = null


func _physics_process(delta: float) -> void:
	# he may wind himself along it first
	if _line.way != ThreadLine.Way.TIED:
		let_go()
		return
	_time += delta
	if _time >= arches_at and not _arched:
		_arched = true
		_line.fling(flings)
		_weaver.shudder(-arches)
		_weaver.body.jolt(jolts)
	if _time >= snaps_at:
		_line.sever(&"shrug")
		let_go()
