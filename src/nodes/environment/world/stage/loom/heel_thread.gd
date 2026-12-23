class_name HeelThread
extends Node2D
## A spool on his heel: from this edge to the feet of whoever flew off it runs a thread, floor at once.

## it holds and will not for long
signal frayed
signal tied

@export var stage: TakeStage
## the old self it follows
@export var puppet: TakePuppet
## px from here he may leave the floor, a leap from farther off lays nothing
@export var takes := 64.0
## it trails him too while his own take runs, to be looked at, not walked on
@export var in_takes := false
## seconds before the strings have the old self that it shows
@export var warns := 0.6
## degrees from which nobody can stand on it
@export var steepest := 40.0

## ticks since somebody flew off, -1 while nobody has
var age := -1
## px gone from this end
var eaten := 0.0:
	set(value):
		if value != eaten:
			eaten = value
			_cut()

var is_burnt := false

var _floor := Vector2.INF
var _from := 0.0
var _end := Vector2.ZERO
var _is_down := false
var _is_going := false

@onready var line: ThreadLine = $Line


func _ready() -> void:
	line.steepest_floor = steepest
	add_to_group(LevelManager.RESETS)
	# after the cast has moved, before he does
	process_physics_priority = -5
	stage.began.connect(reset)
	if not stage.is_node_ready():
		await stage.ready
	stage.cast.round_began.connect(reset)


func reset() -> void:
	line.drop()
	line.modulate = Color.WHITE
	age = -1
	eaten = 0.0
	is_burnt = false
	_floor = Vector2.INF
	_is_down = false


func length() -> float:
	return global_position.distance_to(_end) if age >= 0 and not is_burnt else 0.0


## spot on it, this many px from here
func along(distance: float) -> Vector2:
	return global_position.move_toward(_end, distance)


## px from it to the nearest spot of the thread
func away_from(spot: Vector2) -> float:
	if length() == 0.0:
		return INF
	return spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, global_position, _end))


## gone, until somebody flies again
func burn() -> void:
	is_burnt = true
	line.drop()


func _physics_process(_delta: float) -> void:
	if not puppet.knows_a_take():
		var player := stage.player
		if in_takes and not player.is_dead and player.abilities.has(PlayerAbilities.GLIDE):
			_follow(player.global_position + Vector2(0.0, TakePuppet.FEET), not player.is_on_floor())
	elif not puppet.is_held:
		_follow(puppet.soles(), puppet.is_in_air(puppet.sample()))
		_show_end()
	elif age >= 0:
		if not is_burnt:
			line.roll_up()
		age = -1
		eaten = 0.0
		is_burnt = false
		_floor = Vector2.INF
		_is_down = false


func _follow(feet: Vector2, is_in_air: bool) -> void:
	if age >= 0:
		if not stage.cast.is_caught:
			age += 1
		if _is_down:
			return
		_end = feet
		_is_down = not is_in_air
		# a hop on the ledge leaves nothing
		if _is_down and (feet.x - global_position.x) * _from < takes:
			reset()
			_floor = feet
			return
		_lay()
		if _is_down:
			tied.emit()
	elif not is_in_air:
		_floor = feet
	elif _floor.distance_to(global_position) <= takes and (feet.x - global_position.x) * (feet.x - _floor.x) > 0.0 \
			and absf(feet.x - global_position.x) > 6.0:
		age = 0
		_from = signf(feet.x - global_position.x)
		_end = feet
		_lay()


func _lay() -> void:
	if is_burnt:
		return
	if eaten < length():
		line.stretch(global_position, _end)
		if not puppet.knows_a_take():
			line.collision_layer = 0
		_cut()


func _cut() -> void:
	if age < 0:
		return
	if eaten >= length():
		line.drop()
	elif eaten > 0.0:
		line.trim(eaten if _end.x > global_position.x else 0.0, 0.0 if _end.x > global_position.x else eaten)


func _show_end() -> void:
	var stood := (puppet.tick - puppet.begins() - puppet.part.samples) / float(Engine.physics_ticks_per_second)
	var is_going := age >= 0 and not puppet.is_stood_on and stood > puppet.stays - warns
	if is_going and not _is_going:
		frayed.emit()
	_is_going = is_going
	line.modulate = Color(1.0, 0.6, 0.6, 0.5 if Engine.get_physics_frames() % 12 < 6 else 1.0) if is_going else Color.WHITE
