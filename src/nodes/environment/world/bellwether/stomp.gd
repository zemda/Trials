class_name Stomp
extends Node2D

signal lifted(at: Vector2)
signal fell(at: Vector2)

const HALF := 24.0
const HIGH := 32.0
const FLAT := 0.22
const WET := Color(0.85, 0.93, 0.95)
const FAR := 800.0
const HEARD := 1100.0

@export var length := 512.0
## whose near feet come down here
@export var houses: Array[WalkingHouse] = []

# x of the feet that came down in this tick
var _down: Array[float] = []
# x, seconds left, seconds in all
var _marks: Array[Vector3] = []
var _shown := false
# one bit for each near foot in the air
var _in_air := 0


func _init() -> void:
	# after the houses, before he moves
	process_physics_priority = -9
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	for house in houses:
		house.walks_on(global_position.x, global_position.x + length, global_position.y)
		# the picture he dies in has the foot on him
		house.stamped.connect(func(x: float) -> void: _down.append(x))
	var sound := SoundCue.under(self, HEARD)
	lifted.connect(sound.say_at.bind(&"stomp_comes"))
	fell.connect(sound.say_at.bind(&"stomp"))


func reset() -> void:
	_down.clear()
	_marks.clear()
	_in_air = 0
	queue_redraw()


# for what falls without a house, x as global
func mark(x: float, after: float) -> void:
	_marks.append(Vector3(x, after, after))
	lifted.emit(Vector2(x, global_position.y))


func _physics_process(delta: float) -> void:
	while not _down.is_empty():
		_fall(_down.pop_front())
	for i in range(_marks.size() - 1, -1, -1):
		_marks[i].y -= delta
		if _marks[i].y <= 0.0:
			_fall(_marks[i].x)
			_marks.remove_at(i)
	_watch_feet()
	var player := GameManager.get_player()
	if player == null:
		return
	var near := player.global_position.x > global_position.x - FAR and player.global_position.x < global_position.x + length + FAR
	if near or _shown:
		queue_redraw()


func _watch_feet() -> void:
	for i in houses.size():
		for side in 2:
			var foot := houses[i].near_foot(side)
			var bit := 1 << (i * 2 + side)
			if foot == null or not foot.swings:
				_in_air &= ~bit
			elif _in_air & bit == 0:
				_in_air |= bit
				if _is_over(foot.lands_at().x):
					lifted.emit(Vector2(foot.lands_at().x, global_position.y))


func _is_over(x: float) -> bool:
	return x >= global_position.x and x <= global_position.x + length


func _fall(x: float) -> void:
	if not _is_over(x):
		return
	fell.emit(Vector2(x, global_position.y))
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var body := player.body_rect()
	if body.end.x > x - HALF and body.position.x < x + HALF and body.end.y > global_position.y - HIGH:
		player.die()


func _draw() -> void:
	_shown = false
	for house in houses:
		for side in 2:
			var foot := house.near_foot(side)
			if foot != null and foot.swings:
				_ring(foot.lands_at().x, foot.progress())
	for one in _marks:
		_ring(one.x, 1.0 - one.y / one.z)


func _ring(x: float, gone: float) -> void:
	if x < global_position.x or x > global_position.x + length:
		return
	_shown = true
	draw_set_transform(Vector2(x - global_position.x, 0.0), 0.0, Vector2(1.0, FLAT))
	draw_circle(Vector2.ZERO, HALF * gone, Color(WET, 0.4 + 0.4 * gone))
	draw_arc(Vector2.ZERO, HALF, 0.0, TAU, 24, Color(WET, 0.75 + 0.25 * gone), 10.0)
