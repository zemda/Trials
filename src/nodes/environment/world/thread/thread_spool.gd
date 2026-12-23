class_name ThreadSpool
extends Node2D
## The law of the loom: a flight leaves a thread from where he took off to where he landed. He has three, a fourth rolls up the oldest.

signal laid(line: ThreadLine)

## a body outside the tiles that is timber all the same
const TIMBER := &"takes_knots"
const HELD: Array[StringName] = [&"HAULED", &"CARRIED", &"RECALL"]
## px in one tick, more is a portal
const LEAP := 40.0
const STEP := 8.0
const TILE := 16.0
## px over the ground a thread has to be free
const CLEAR := 5.0
## px over his feet it is tied to him
const BACK := Vector2(0.0, 17.0)

## in tiles, outside of it he has no thread
@export var size := Vector2i(40, 24)
@export var stock := 3
## px, a shorter one is not worth it
@export var shortest := 64.0
## how far he is held on the thread he walks on
@export var snap := 9.0
@export_flags_2d_physics var rock := 1

var _tied: Array[ThreadLine] = []
var _free: Array[ThreadLine] = []
var _loose: ThreadLine
var _ground := Vector2.INF
var _ground_line: ThreadLine
## the edge he left it over, and how far from him it was looked for
var _lip := Vector2.INF
var _looked := Vector2.INF
var _knots_hold := false
var _over_gap := false
var _last := Vector2.INF
var _probe := RayCast2D.new()
var _usual_snap := 1.0
var _ray := PhysicsRayQueryParameters2D.new()
var _spot := PhysicsPointQueryParameters2D.new()
var _player: Player

@onready var _pays: SoundLoop = $Pays


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	process_physics_priority = 10
	_player = GameManager.get_player()
	_usual_snap = _player.floor_snap_length
	_ray.collision_mask = rock
	_spot.collision_mask = rock
	for child in get_children():
		var line := child as ThreadLine
		if line == null:
			continue
		_free.append(line)
		line.gone.connect(_free.append)
		line.severed.connect(_drop)
	_probe.enabled = false
	_probe.collision_mask = rock
	_probe.top_level = true
	add_child(_probe)


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.floor_snap_length = _usual_snap


func _physics_process(delta: float) -> void:
	# a level started on its own has him one tick later
	if not is_instance_valid(_player) or not _player.is_node_ready():
		return
	var body := _player.body_rect()
	var feet := Vector2(body.get_center().x, body.end.y)
	var leapt := feet.distance_to(_last) > LEAP
	_last = feet
	if _player.is_dead or not _covers(feet) or _is_held() or leapt:
		_forget()
		return
	if _player.is_on_floor():
		var under := _line_under()
		# at a lip both bear him, the knot goes to the timber
		if under != null and _on_timber(body):
			under = null
		if _loose != null:
			_land(feet, under)
		_ground = feet
		_ground_line = under
		_looked = Vector2.INF
		_knots_hold = under != null or _on_timber(body)
		_over_gap = false
		var strung := under != null or ThreadLine.borne == Engine.get_physics_frames()
		_player.floor_snap_length = snap if strung else _usual_snap
	elif _ground != Vector2.INF:
		_fly(feet, delta)


func reset() -> void:
	_forget()
	while not _tied.is_empty():
		_tied.pop_front().roll_up()


func lines() -> Array[ThreadLine]:
	return _tied


## behind him in the air, else the last one that was tied
func newest() -> ThreadLine:
	return _loose if _loose != null or _tied.is_empty() else _tied.back()


## from now on somebody else has it
func give_away(line: ThreadLine) -> void:
	_tied.erase(line)
	if line == _loose:
		_loose = null
		_pays.turn(false)


## one that is there without a flight, null while all of them are still in use
func lay(from: Vector2, to: Vector2) -> ThreadLine:
	if _free.is_empty():
		return null
	var line: ThreadLine = _free.pop_back()
	line.tie(from, to, false)
	_tied.append(line)
	return line


func _fly(feet: Vector2, delta: float) -> void:
	if _loose == null:
		if _free.is_empty():
			return
		_loose = _free.pop_back()
	var from := _begins(feet)
	_loose.trail(from, feet - BACK, _would_hold(from, feet), delta)
	_loose.look_steep(_loose.climbs(from, feet))
	_pays.global_position = feet
	_pays.turn(_loose.holds)


## where the thread would be tied behind him, looking only at the ground that is new under him
func _begins(feet: Vector2) -> Vector2:
	if _ground_line != null:
		return _ground
	var side := signf(feet.x - _ground.x)
	if _looked == Vector2.INF or (_looked.x - _ground.x) * side < 0.0:
		_looked = _ground
		_lip = Vector2.INF
	if _lip == Vector2.INF and absf(feet.x - _ground.x) > absf(_looked.x - _ground.x):
		_lip = _edge(_looked, feet)
		_looked = Vector2(feet.x, _ground.y)
	return _ground if _lip == Vector2.INF or (feet.x - _lip.x) * side < 0.0 else _lip


func _would_hold(from: Vector2, feet: Vector2) -> bool:
	# one ray down to the height he left
	var low := maxf(_ground.y + 6.0, feet.y + 1.0)
	var found := _look(Vector2(feet.x, minf(feet.y, _ground.y - 6.0)), low)
	var below := _probe.get_collision_point().y if found else feet.y
	var other := not found or absf(below - _ground.y) >= 4.0
	_over_gap = _over_gap or not found or feet.y > _ground.y + 8.0
	if not _knots_hold or _ground_line != null and _ground_line not in _tied:
		return false
	if _ground_line != null and feet.x > _ground_line.left.x and feet.x < _ground_line.right.x \
			and feet.y < _ground_line.height_at(feet.x) + 8.0:
		return false
	if not _over_gap and not other:
		return false
	# how high he flies above ground adds no length
	var drop := below - from.y if found and other else maxf(feet.y - from.y, 0.0)
	return Vector2(feet.x - from.x, drop).length() >= shortest and _is_clear(from, feet)


## tiles take knots, iron, warp and cloth do not
func _on_timber(body: Rect2) -> bool:
	# he still stands with the last tenth of a px
	for x: float in [body.get_center().x, body.position.x, body.end.x]:
		if _look(Vector2(x, body.end.y - 4.0), body.end.y + 4.0):
			var under := _probe.get_collider()
			if under is TileMapLayer or (under as Node).is_in_group(TIMBER):
				return true
	return false


func _look(from: Vector2, down_to: float) -> bool:
	_probe.global_position = from
	_probe.target_position = Vector2(0.0, down_to - from.y)
	_probe.force_raycast_update()
	return _probe.is_colliding()


func _land(feet: Vector2, under: ThreadLine) -> void:
	var line := _loose
	_loose = null
	_pays.turn(false)
	var a := _ground if _ground_line != null else _edge(_ground, feet)
	var b := feet if under != null else _edge(feet, _ground)
	if feet.y > _ground.y and _ends_at_wall(b, _ground):
		b = Vector2.INF
	var same := under == _ground_line and (under != null or a == Vector2.INF and absf(_ground.y - feet.y) < 4.0)
	# the lower ground runs on under the upper one, there it stays where he stood
	a = _ground if a == Vector2.INF else a
	b = feet if b == Vector2.INF else b
	var cut_off := _ground_line != null and _ground_line not in _tied
	if same or cut_off or not _knots_hold or not (under != null or _on_timber(_player.body_rect())) \
			or a.distance_to(b) < shortest or not _is_clear(a, b):
		line.roll_up()
		return
	line.hangs_on.assign([_ground_line, under].filter(func(other: ThreadLine) -> bool: return other != null))
	line.tie(a, b)
	_tied.append(line)
	if _tied.size() > stock:
		_drop_oldest(line, under)
	laid.emit(line)


## not the one he stands on nor what the new one is tied to
func _drop_oldest(newest: ThreadLine, under: ThreadLine) -> void:
	for line in _tied:
		if not line.stays and line != newest and line != under and line not in newest.hangs_on:
			_drop(line)
			return


func _drop(line: ThreadLine) -> void:
	if line not in _tied:
		return
	_tied.erase(line)
	line.roll_up()
	for other: ThreadLine in _tied.duplicate():
		if line in other.hangs_on:
			_drop(other)


func _forget() -> void:
	if _loose != null:
		_loose.roll_up()
		_loose = null
		_pays.turn(false)
	_ground = Vector2.INF
	_ground_line = null
	_player.floor_snap_length = _usual_snap


func _is_held() -> bool:
	return _player.is_attached_to_rope or _player.is_hooked() or _player.fsm.current_state.state_name in HELD


func _covers(at: Vector2) -> bool:
	return Rect2(global_position - Vector2(size) * TILE * 0.5, Vector2(size) * TILE).has_point(at)


func _line_under() -> ThreadLine:
	for line in _tied:
		if line.carries(_player):
			return line
	return null


## the edge of the ground a spot is on towards the other one, INF when it goes on until there
func _edge(from: Vector2, to: Vector2) -> Vector2:
	var side := signf(to.x - from.x)
	# his body still stands when its middle is past the edge
	var x := from.x - STEP * side
	while (to.x - x) * side > 0.0:
		x += STEP * side
		if not _hits(Vector2(x, from.y - 6.0), Vector2(x, from.y + 6.0)):
			return Vector2(roundf((x - STEP * 0.5 * side) / TILE) * TILE, roundf(from.y))
	return Vector2.INF


## the ground there does not end over a gap, a wall stands on it
func _ends_at_wall(lip: Vector2, to: Vector2) -> bool:
	if lip == Vector2.INF:
		return false
	_spot.position = lip + Vector2(signf(to.x - lip.x) * 2.0, -6.0)
	return not get_world_2d().direct_space_state.intersect_point(_spot, 1).is_empty()


func _is_clear(from: Vector2, to: Vector2) -> bool:
	var way := (to - from).normalized() * CLEAR
	return not _hits(from + way + Vector2(0.0, -CLEAR), to - way + Vector2(0.0, -CLEAR))


func _hits(from: Vector2, to: Vector2) -> bool:
	_ray.from = from
	_ray.to = to
	return not get_world_2d().direct_space_state.intersect_ray(_ray).is_empty()
