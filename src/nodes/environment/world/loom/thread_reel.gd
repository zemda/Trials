class_name ThreadReel
extends Hauler
## X winds him back along the thread he went over last, to where he came onto it. A flat one throws him on along its line, a ladder throws him up. Once until he has stood again.

## the ability and its key
const ACTION := &"reel"
## px under which he is at a place
const NEAR := 0.5
## share of the way he should make in a tick, under it something is in his way
const STUCK := 0.25
const STUCK_TIME := 0.05
## px from its end where he steps onto a thread
const STEP := 24.0

@export var spool: ThreadSpool
@export var speed := 600.0
## share of his way to the side a ladder leaves him, the rest of the speed goes up
@export_range(0.0, 1.0) var sideways := 0.5
## seconds it goes tight before it takes him
@export var tight_time := 0.1
## seconds a press is remembered
@export var buffer := 0.1
## px around his body that still touch a thread
@export var reach := 12.0
## px he may stand from its end on the same floor, it drags him there first
@export var drags_from := 0.0
## px between the middle of his body and an edge he passes
@export var beside := 8.0
@export var dyed := Color(0.72, 0.47, 0.86)

var _line: ThreadLine
## in the order he went over them
var _crossed: Array[ThreadLine] = []
var _walked: ThreadLine
var _came := Vector2.INF
var _asked := 0.0
var _spent := false
var _time := 0.0
var _stuck := 0.0
var _dragged := false
var _start := Vector2.ZERO
var _target := Vector2.ZERO
var _way := Vector2.ZERO
var _arrives := Vector2.ZERO
var _before := Vector2.ZERO
var _ends_at := Callable()
var _ray := PhysicsRayQueryParameters2D.new()

@onready var _player: Player = GameManager.get_player()
@onready var _glow: Sprite2D = $Glow
@onready var _cue: SoundCue = $Cue
@onready var _winds: SoundLoop = $Winds


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	# after the spool
	process_physics_priority = 15
	_ray.collision_mask = spool.rock
	spool.laid.connect(_went_over)


func reset() -> void:
	_crossed.clear()
	_walked = null
	_asked = 0.0
	_spent = false


func is_pulling() -> bool:
	return _line != null


func pull(delta: float) -> Vector2:
	var feet := _feet()
	_line.tighten(_ends_at, dyed, delta)
	_line.z_index = _front()
	var along := Vector2(_start.x - feet.x, 0.0)
	_dragged = _dragged and absf(along.x) > speed * delta
	if _dragged:
		return _wind(feet, along, along.normalized(), delta)
	_time += delta
	if _time < tight_time:
		var left := 1.0 - _time / tight_time
		return (_start + _arrives * _time * left * left - feet) / delta
	var way := _target - feet
	if way.dot(_way) <= NEAR:
		var thrown := _throw()
		_player.jump.launch()
		_cue.say_at(feet, &"flung")
		_let_line_go()
		return thrown
	return _wind(feet, way, _way, delta)


func comes_from() -> Vector2:
	return _line.began if is_pulling() else Vector2.INF


func _wind(feet: Vector2, way: Vector2, along: Vector2, delta: float) -> Vector2:
	_winds.global_position = feet
	_winds.turn(true)
	_stuck = _stuck + delta if (feet - _before).dot(along) < speed * delta * STUCK else 0.0
	_before = feet
	if _stuck > STUCK_TIME:
		_let_line_go()
		return Vector2.ZERO
	return way.normalized() * minf(speed, way.length() / delta)


func _throw() -> Vector2:
	if _way.y > 0.0 or not _line.climbs(_start, _target):
		return _way * speed
	var aside := _way.x * sideways
	return Vector2(aside, -sqrt(1.0 - aside * aside)) * speed


func let_go() -> void:
	if _line != null:
		_let_line_go()


func _physics_process(delta: float) -> void:
	# a level started on its own has him one tick later
	if not is_instance_valid(_player) or not _player.is_node_ready():
		return
	_asked = buffer if Input.is_action_just_pressed(ACTION) else maxf(_asked - delta, 0.0)
	_spent = _spent and not _player.is_on_floor()
	_watch_feet()
	var line := _ready_line()
	_show_end(line)
	if _asked > 0.0 and line != null and _touches(line) and can_haul(_player):
		_take(line)


func _ready_line() -> ThreadLine:
	if _spent or is_pulling() or not _player.abilities.has(ACTION):
		return null
	var line := _last_crossed()
	return line if line != null and line.holds and line.way in [ThreadLine.Way.LOOSE, ThreadLine.Way.TIED] else null


func _last_crossed() -> ThreadLine:
	var newest := spool.newest()
	if newest != null and newest.way == ThreadLine.Way.LOOSE:
		return newest
	while not _crossed.is_empty() and _crossed.back() not in spool.lines():
		_crossed.pop_back()
	return newest if _crossed.is_empty() else _crossed.back()


func _watch_feet() -> void:
	var under: ThreadLine = null
	for line in spool.lines():
		if line.carries(_player):
			under = line
	if under == _walked:
		return
	var feet := _feet()
	if _walked != null and _came != Vector2.INF and _player.is_on_floor() and feet.distance_to(_came) > _walked.length() - STEP:
		_walked.began = _came
		_went_over(_walked)
	_walked = under
	_came = Vector2.INF
	if under != null:
		var end := under.left if feet.distance_to(under.left) < feet.distance_to(under.right) else under.right
		_came = end if feet.distance_to(end) < STEP else Vector2.INF


func _went_over(line: ThreadLine) -> void:
	_crossed.erase(line)
	_crossed.append(line)


func _take(line: ThreadLine) -> void:
	_asked = 0.0
	_time = 0.0
	_stuck = 0.0
	_line = line
	spool.give_away(line)
	_dragged = not _is_beside(line)
	_start = _end(line) if _dragged else _nearest(line)
	_target = line.began
	# the body passes beside the upper one, over the lower one
	if _start.y > _target.y:
		_target += Vector2(signf(_start.x - _target.x) * beside, -1.0)
	else:
		_target.y -= 1.0
		if line.way == ThreadLine.Way.TIED:
			_start.x += signf(_target.x - _start.x) * beside
	_way = (_target - _start).normalized()
	_arrives = Vector2.ZERO if _player.is_on_floor() else _player.velocity
	_before = _feet()
	haul(_player)
	_ends_at = _near_end.bind(_feet() - ThreadSpool.BACK - _player.global_position)


func _let_line_go() -> void:
	_spent = true
	if _winds.is_inside_tree():
		_winds.turn(false)
	_line.roll_up()
	_line = null


func _touches(line: ThreadLine) -> bool:
	return _is_beside(line) or _is_dragged_to(_end(line))


func _is_beside(line: ThreadLine) -> bool:
	if line.way == ThreadLine.Way.LOOSE:
		return true
	var at := _nearest(line)
	return at.distance_to(line.began) >= spool.shortest and _player.body_rect().grow(reach).has_point(at)


func _is_dragged_to(end: Vector2) -> bool:
	var feet := _feet()
	if absf(end.x - feet.x) > drags_from or absf(end.y - feet.y) > reach or not _player.is_on_floor():
		return false
	_ray.from = _player.body_rect().get_center()
	_ray.to = Vector2(end.x, _ray.from.y)
	return get_world_2d().direct_space_state.intersect_ray(_ray).is_empty()


func _end(line: ThreadLine) -> Vector2:
	return line.right if line.began == line.left else line.left


## his place on the thread
func _nearest(line: ThreadLine) -> Vector2:
	if line.way == ThreadLine.Way.LOOSE:
		return _feet()
	return Geometry2D.get_closest_point_to_segment(_feet(), line.left, line.right)


func _feet() -> Vector2:
	var body := _player.body_rect()
	return Vector2(body.get_center().x, body.end.y)


func _show_end(line: ThreadLine) -> void:
	_glow.visible = line != null
	if line == null:
		return
	_glow.global_position = _end(line)
	_glow.modulate = Color(dyed, 1.0 if _touches(line) else 0.45)
