class_name Stumble
extends Node
## a tired house: from his landing, or start(), its lights flicker, then it goes under

signal stumbled

const FLICKER := 0.24
const TREMBLE := 1.5
const BUCKLING := 480.0

@export var house: WalkingHouse
## seconds from the start
@export var holds := 2.2
## px it drops at once when he lands
@export var buckles := 0.0
## px/s it sinks with, at once under when 0
@export var sinks := 0.0
## off when only a signal starts it
@export var starts_itself := true

var _time := -1.0
var _dropped := 0.0
var _gone := false


func _init() -> void:
	# ahead of the houses
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func reset() -> void:
	_time = -1.0
	_dropped = 0.0
	_gone = false
	set_physics_process(true)


func start() -> void:
	_time = maxf(_time, 0.0)


func _physics_process(delta: float) -> void:
	if _time < 0.0:
		if starts_itself and WalkingHouse.mount() == house:
			start()
		return
	_time += delta
	if _time < holds:
		_dropped = move_toward(_dropped, buckles, BUCKLING * delta)
		house.blackout = fmod(_time, FLICKER) < FLICKER * 0.4
		house.lift = -_dropped + TREMBLE * sin(TAU * _time / FLICKER)
		return
	if not _gone:
		_gone = true
		house.blackout = true
		if sinks <= 0.0:
			house.go_under()
		stumbled.emit()
	_dropped += sinks * delta
	house.lift = -_dropped
	if house.deck_height() > WalkingHouse.water() + house.build.ridge:
		set_physics_process(false)
