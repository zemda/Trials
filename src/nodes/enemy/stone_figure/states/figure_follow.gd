extends FSMState
## gets up and goes to the heart, as far as its leash, its floor, the walls and the one ahead allow

## px behind the one ahead
const BEHIND := 24.0
## px between two looks for floor
const PROBE := 4.0

var _span := Vector2.ZERO
var _peers: Array[StoneFigure] = []
var _walls: Array[Node] = []
var _looked := false
var _ford: StoneFord
## since it last stood still it went over the shoulders of others
var _crosses := false
## figures in the level when the peers were gathered, an arch adds and takes them
var _crowd := 0


func _enter() -> void:
	_crowd = 0


func update(delta: float) -> void:
	var figure := host as StoneFigure
	if not figure.stirs:
		if _crosses:
			_crosses = false
			figure.global_position.x = _ford.footing(figure)
		return
	if not _looked:
		_look_around(figure)
	if _crowd != get_tree().get_node_count_in_group(StoneFigure.GROUP):
		_gather(figure)
	if figure.risen < 1.0:
		if figure.risen == 0.0:
			figure.rose.emit()
		figure.risen = minf(figure.risen + delta / figure.getting_up, 1.0)
		if figure.risen < 1.0:
			figure.pace = figure.speed * 0.5
			figure.pose(StoneFigure.Pose.KNEELS if figure.risen < 0.4 else StoneFigure.Pose.RISES, true)
			return
	var to := figure.heart().x - figure.global_position.x
	var way := signf(to)
	var far := maxf(absf(to) - figure.reach, 0.0)
	var before := figure.position.x
	if way != 0.0:
		figure.face(way)
		var step := minf(minf(far, figure.speed * delta), _room(figure, way))
		if figure.is_shone_out():
			step = _to_edge(figure, step, figure.speed * delta)
		figure.position.x = clampf(before + way * step, _span.x, _span.y)
	_crosses = _ford != null and _ford.carries(figure.global_position)
	var went := absf(figure.position.x - before)
	figure.walked += went
	figure.pace = went / delta
	var pose := StoneFigure.Pose.BEGS if far < 14.0 else (StoneFigure.Pose.REACHES if far < 60.0 else StoneFigure.Pose.STANDS)
	figure.pose(pose)


## px it can go that way before a wall or the one ahead
func _room(figure: StoneFigure, way: float) -> float:
	var at := figure.global_position
	var room := INF
	for other in _peers:
		var ahead := (other.global_position.x - at.x) * way
		# nobody overtakes, of two in one spot the first goes first
		if other.risen > 0.0 and (ahead > 0.0 or ahead == 0.0 and other.get_index() < figure.get_index()):
			room = minf(room, maxf(ahead - BEHIND, 0.0))
	for wall in _walls:
		var rect: Rect2 = wall.wall_rect()
		if rect.end.y <= at.y - StoneFigure.KNELT + 2.0 or rect.position.y >= at.y or not rect.has_area():
			continue
		if (rect.get_center().x - at.x) * way > 0.0:
			var near := rect.position.x if way > 0.0 else rect.end.x
			room = minf(room, maxf((near - at.x) * way - StoneFigure.HALF, 0.0))
	return room


## px towards him that end at the light of his flame, back out of it if it is in there, behind whoever goes first
func _to_edge(figure: StoneFigure, step: float, most: float) -> float:
	var x := figure.global_position.x
	var side := signf(x - figure.flame.middle())
	var ahead := 0
	for other in _peers:
		var off := (other.global_position.x - x) * side
		if other.risen > 0.0 and other.shuns_fire and signf(other.global_position.x - figure.flame.middle()) == side \
				and (off < 0.0 or off == 0.0 and other.get_index() < figure.get_index()):
			ahead += 1
	var room := figure.flame.to_edge(x) - ahead * BEHIND
	if room < 0.0:
		return maxf(maxf(room, -most), -_room(figure, -signf(figure.heart().x - x)))
	return minf(step, room)


## who shares its floor
func _gather(figure: StoneFigure) -> void:
	_crowd = get_tree().get_node_count_in_group(StoneFigure.GROUP)
	_peers.clear()
	for other: StoneFigure in get_tree().get_nodes_in_group(StoneFigure.GROUP):
		if other != figure and absf(other.global_position.y - figure.global_position.y) < 8.0:
			_peers.append(other)


## once, when the ground is there: what stands in its way and where its floor ends
func _look_around(figure: StoneFigure) -> void:
	_looked = true
	_walls = get_tree().get_nodes_in_group(StoneFigure.WALLS)
	for ford: StoneFord in get_tree().get_nodes_in_group(StoneFord.GROUP):
		if absf(ford.global_position.y - figure.global_position.y) < 8.0:
			_ford = ford
	var home := figure.position.x
	_span = Vector2(home - figure.leash.x, home + figure.leash.y)
	var to_world := figure.global_position - figure.position
	var floor_y := figure.global_position.y
	if _ground(figure, Vector2(figure.global_position.x, floor_y + 4.0)):
		_span = Vector2(_end(figure, -1.0, _span.x + to_world.x) - to_world.x, _end(figure, 1.0, _span.y + to_world.x) - to_world.x)


## the furthest it can stand that way without hanging over the lip or standing in a wall
func _end(figure: StoneFigure, way: float, limit: float) -> float:
	var at := figure.global_position.x
	var floor_y := figure.global_position.y
	while at != limit:
		var next := move_toward(at, limit, PROBE)
		var front := next + way * (StoneFigure.HALF - 1.0)
		if not _ground(figure, Vector2(front, floor_y + 4.0)) or _ground(figure, Vector2(front, floor_y - 8.0)) \
				or _ground(figure, Vector2(front, floor_y - figure.shoulders + 4.0)):
			break
		at = next
	return at


func _ground(figure: StoneFigure, point: Vector2) -> bool:
	if _ford != null and _ford.carries(point):
		return true
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = 1
	for hit: Dictionary in figure.get_world_2d().direct_space_state.intersect_point(query, 4):
		if hit.collider is TileMapLayer or (hit.collider as Node).is_in_group(StoneFigure.FLOORS):
			return true
	return false
