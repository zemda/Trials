class_name DeadDrover
extends OnHouse
## his house goes down, the bell on his crook still swings and the windows answer every stroke

signal struck

# rad and rad/s while the herd gallops, rad once it falters
const GALLOPS := Vector2(0.22, 5.6)
const SWINGS := 0.6
const FIRST := 0.4
const FOLLOWS := 18.0
const BLOWS := 0.35
# px, all of him
const DRY := 64.0

@export var bell: Node2D
## cuts off what is under water
@export var dry: Control
## s from stroke to stroke
@export var pause := 1.2
## s the windows burn for one
@export var burns := 0.55

var _time := 0.0
var _swings := false


func _ready() -> void:
	# after the Stumble of his house, ahead of the house
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	house.trembled.connect(_falters)
	house.woke.connect(reset)
	house.went_under.connect(reset)


func reset() -> void:
	_swings = false
	_time = 0.0
	queue_redraw()


func _falters() -> void:
	_swings = true
	_time = pause - FIRST


func _physics_process(delta: float) -> void:
	_time += delta
	if not _swings:
		return
	var since := fmod(_time, pause)
	if since < delta:
		struck.emit()
	var answers := _time >= pause and since < burns
	house.lit = float(answers)
	if answers:
		house.blackout = false
	queue_redraw()


func _process(delta: float) -> void:
	var goal := SWINGS * cos(PI * _time / pause) if _swings else GALLOPS.x * sin(GALLOPS.y * _time)
	bell.rotation = lerpf(bell.rotation, goal, 1.0 - exp(-FOLLOWS * delta))
	dry.size.y = clampf(WalkingHouse.water() - house.deck_height() - dry.position.y, 0.0, DRY)


func _draw() -> void:
	var age := fmod(_time, pause) / BLOWS
	if not _swings or _time < pause or age >= 1.0:
		return
	var from := dry.position + bell.position + Vector2(0.0, 9.0)
	for side: float in [0.0, PI]:
		draw_arc(from, 11.0 + 26.0 * sqrt(age), side - 0.8, side + 0.8, 8, Color(BellWave.COLOR, 0.9 * (1.0 - age)), BellWave.WIDTH)
