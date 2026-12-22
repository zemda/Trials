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


func update(delta: float) -> void:
	var figure := host as StoneFigure
	if not figure.stirs:
		return
	if not _looked:
		_look_around(figure)
	if figure.risen < 1.0:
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
		figure.position.x = clampf(before + way * step, _span.x, _span.y)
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


## once, when the ground is there: who shares its floor, and where that floor ends
func _look_around(figure: StoneFigure) -> void:
	_looked = true
	_walls = get_tree().get_nodes_in_group(StoneFigure.WALLS)
	for other: StoneFigure in get_tree().get_nodes_in_group(StoneFigure.GROUP):
		if other != figure and absf(other.global_position.y - figure.global_position.y) < 8.0:
			_peers.append(other)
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
				or _ground(figure, Vector2(front, floor_y - StoneFigure.HEIGHT + 4.0)):
			break
		at = next
	return at


func _ground(figure: StoneFigure, point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = 1
	for hit: Dictionary in figure.get_world_2d().direct_space_state.intersect_point(query, 4):
		if hit.collider is TileMapLayer:
			return true
	return false
