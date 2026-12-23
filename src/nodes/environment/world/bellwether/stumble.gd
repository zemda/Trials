class_name Stumble
extends Node
## a tired house: from his landing, or start(), its lights flicker, then it goes under

signal stumbled

const FLICKER := 0.24
const TREMBLE := 1.5
const BUCKLING := 480.0
# s of shudder, s to get up, s it stands however late he rings
const RALLY := Vector3(0.3, 1.2, 1.0)
const SHUDDER := 4.0
const TIRES := 40.0

@export var house: WalkingHouse
## seconds from the start
@export var holds := 2.2
## px it drops at once when he lands
@export var buckles := 0.0
## px/s it sinks with, at once under when 0
@export var sinks := 0.0
## off when only a signal starts it
@export var starts_itself := true
## a ring gets it up once more, then its windows go out and it is gone
@export var rallies := false

var _time := -1.0
var _dropped := 0.0
var _buckled := 0.0
# _time of the ring, and when it is over
var _rung := INF
var _until := 0.0
var _gone := false

@onready var _straw: CPUParticles2D = $Straw


func _init() -> void:
	# ahead of the houses
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(BellWave.HEARERS)


func reset() -> void:
	_time = -1.0
	_dropped = 0.0
	_buckled = 0.0
	_rung = INF
	_gone = false
	_straw.restart()
	_straw.emitting = false
	set_physics_process(true)


func start() -> void:
	if _time >= 0.0:
		return
	_time = 0.0
	_until = holds
	_straw.emission_rect_extents.x = house.build.deck.y
	_straw.emitting = true
	house.trembled.emit()


func ring_passes(from: Vector2, _was: float, now: float, _what: BellWave.Call) -> bool:
	if absf(house.at.x - from.x) >= now:
		return false
	if rallies and _time >= 0.0 and _time < _until and _rung == INF:
		_rung = _time
		_until = maxf(holds, _time + RALLY.x + RALLY.y + RALLY.z)
		house.woke.emit()
	return true


func _physics_process(delta: float) -> void:
	if _time < 0.0:
		if starts_itself and WalkingHouse.mount() == house:
			start()
		return
	_time += delta
	if _time < _until:
		_buckled = move_toward(_buckled, buckles, BUCKLING * delta)
		_dropped = _buckled
		var trembles := TREMBLE
		if _rung == INF:
			house.blackout = fmod(_time, FLICKER) < FLICKER * 0.4
		else:
			var up := _rung + RALLY.x + RALLY.y
			var tired := clampf((_time - up) / (_until - up), 0.0, 1.0)
			_dropped = _buckled * (1.0 - smoothstep(_rung + RALLY.x, up, _time)) + TIRES * tired
			trembles *= SHUDDER if _time < up else 1.0 + tired
			house.blackout = false
			house.lit = 1.0 - tired
		house.lift = -_dropped + trembles * sin(TAU * _time / FLICKER)
		_straw.transform = house.on_picture(Vector2(0.0, house.build.eave))
		return
	if not _gone:
		_gone = true
		_straw.emitting = false
		house.blackout = true
		if sinks <= 0.0:
			house.go_under()
		else:
			house.went_under.emit()
		stumbled.emit()
	_dropped += sinks * delta
	house.lift = -_dropped
	if house.deck_height() > WalkingHouse.water() + house.build.ridge:
		set_physics_process(false)
