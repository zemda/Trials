class_name ForegroundWatch
extends Node
## Knows what must stay visible: everything in the level with a body, and what the player can land on or grab next.

## objects without a body
const BODILESS: Array[StringName] = [LevelManager.STORABLE, SwitchTarget.TRIGGERS, &"echo_shrines", &"echo_wards"]
const PLAYER_SIZE := Vector2(16.0, 32.0)
## ground and ropes further from the player than this may pass behind a piece
const REACH := 240.0
## seconds ahead of him for which that holds, else pieces come in for a moment only
const AHEAD := 0.5
## things this close to the view are followed every frame
const FOLLOW_MARGIN := 192.0
## frames until a thing far from the view is looked at again
const TURNS := 16
## a view that moves further than this between two looks wakes the whole level
const JUMP := 32.0

var level: Node
## px of the view that must stay free too
var calm := Rect2()
# where everything stands when the level starts, pieces are placed by it so that every load looks the same
var _homes: Array[Rect2] = []
var _things: Array[SeenThing] = []
var _awake: Array[SeenThing] = []
var _turn := 0
var _bodiless: Array[Node2D] = []
var _ropes: Array[Rope] = []
var _solid_cells := {}
var _landings: LandingSpots
var _tree_changed := true
var _player: CharacterBody2D
# the player, what else is in the view, then the ground and ropes around him
var _seen: Array[Rect2] = []
var _in_view := 0
var _seen_view := Rect2()
var _seen_frame := -1
var _picture := Transform2D.IDENTITY


func _ready() -> void:
	for node in level.find_children("*", "Node2D", true, false):
		if node is TileMapLayer and node.owner == level:
			_track_ground(node)
		else:
			_track(node)
	_landings = LandingSpots.from_cells(_solid_cells)
	_refresh()
	_note_homes()
	get_tree().node_added.connect(_track)
	get_tree().node_added.connect(_mark_tree_changed.unbind(1))
	get_tree().node_removed.connect(_mark_tree_changed.unbind(1))


## true when something the player must see starts inside the rect, anywhere in the level
func covers(area: Rect2) -> bool:
	return _homes.any(area.intersects)


## everything in the level that starts in sight and every edge to land on
func must_see() -> Array[Rect2]:
	var seen := _homes.filter(func(home: Rect2) -> bool: return home.position.is_finite())
	_landings.collect_all(seen)
	return seen


func covers_ground(area: Rect2) -> bool:
	var first := _cell_of(area.position)
	var last := _cell_of(area.end)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			if _solid_cells.has(Vector2i(x, y)):
				return true
	return false


## the areas asked for lie in the picture, what is seen may stand in a hall that hangs upside down
func hang(picture: Transform2D) -> void:
	_picture = picture
	_seen_frame = -1


## true when something the player must see is inside a rect near the view right now
func hides(area: Rect2) -> bool:
	_look()
	for i in _in_view:
		if area.intersects(_seen[i]):
			return true
	return false


## px between a rect near the view and what the player must see, land on or grab, at most limit
func gap(area: Rect2, limit: float, bodies_only := false) -> float:
	_look()
	area = _picture * area
	var around := area.grow(limit)
	var nearest := limit
	for i in _in_view if bodies_only else _seen.size():
		var seen := _seen[i]
		if around.intersects(seen):
			nearest = minf(nearest, (seen.position - area.end).max(area.position - seen.end).max(Vector2.ZERO).length())
	return nearest


func _mark_tree_changed() -> void:
	_tree_changed = true


func _refresh() -> void:
	_tree_changed = false
	_player = get_tree().get_first_node_in_group(Player.GROUP) as CharacterBody2D
	_bodiless.clear()
	for group in BODILESS:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node2D and not node is CollisionObject2D:
				_bodiless.append(node)
	_ropes.assign(get_tree().get_nodes_in_group(Climbable.GROUP).filter(func(node: Node) -> bool: return node is Rope))


func _note_homes() -> void:
	for thing in _things:
		_homes.append(thing.bounds)
	for node in _bodiless:
		_homes.append(Rect2(_middle_of(node), Vector2.ZERO))
	for rope in _ropes:
		for point in rope.point_positions():
			_homes.append(Rect2(point, Vector2.ZERO).grow(SeenThing.SLACK))
	for cog: Cog in level.find_children("*", "Cog", true, false):
		_homes.append(Rect2(cog.global_position, Vector2.ZERO).grow(cog.radius + Cog.RIM))
	for rail: RailHook in level.find_children("*", "RailHook", true, false):
		for step in ceili(rail.route_length() / SolidGrid.TILE) + 1:
			var point := rail.to_global(rail.point_at(step * SolidGrid.TILE))
			_homes.append(Rect2(point, Vector2.ZERO).grow(SolidGrid.TILE * 0.5))


# gathers what is in the view once per frame, however many pieces ask
func _look() -> void:
	var shown := DepthPlane.view_rect(get_viewport())
	var view := shown.grow(FOLLOW_MARGIN)
	var frame := Engine.get_process_frames()
	var jumped := view.position.distance_to(_seen_view.position) > JUMP
	if frame == _seen_frame and not jumped:
		return
	_seen_frame = frame
	_seen_view = view
	if _tree_changed:
		_refresh()
	_wake(view.grow(TURNS * JUMP), jumped)
	_seen.clear()
	if _player != null:
		_seen.append(Rect2(_player.global_position - Vector2(PLAYER_SIZE.x * 0.5, PLAYER_SIZE.y), PLAYER_SIZE))
	for thing in _awake:
		if thing.bounds.intersects(view):
			thing.update()
			_seen.append(thing.bounds)
	for node in _bodiless:
		var middle := _middle_of(node)
		if view.has_point(middle):
			_seen.append(Rect2(middle, Vector2.ZERO))
	if calm.has_area():
		var px := shown.size / get_viewport().get_visible_rect().size
		_seen.append(Rect2(shown.position + calm.position * px, calm.size * px))
	_in_view = _seen.size()
	if _player != null:
		var way := (_player.velocity * AHEAD).limit_length(REACH)
		_look_around(Rect2(_player.global_position, Vector2.ZERO).expand(_player.global_position + way))


# what is far from the view sleeps, a share of the level is asked again every frame
func _wake(around: Rect2, all: bool) -> void:
	_turn = (_turn + 1) % TURNS
	for i in range(0 if all else _turn, _things.size(), 1 if all else TURNS):
		var thing := _things[i]
		thing.update()
		var near := thing.bounds.intersects(around)
		if near and not thing.awake:
			_awake.append(thing)
		elif thing.awake and not near:
			_awake.erase(thing)
		thing.awake = near


func _look_around(path: Rect2) -> void:
	var near := path.grow(REACH)
	_landings.collect(near, _seen)
	for rope in _ropes:
		var hanging := Rect2(rope.global_position, Vector2.ZERO)
		if not hanging.grow(rope.max_held_length()).intersects(near):
			continue
		for point in rope.point_positions():
			hanging = hanging.expand(point)
		if hanging.intersects(near):
			_seen.append(hanging.intersection(near))


func _track(node: Node) -> void:
	if not (node is CollisionObject2D or node is TileMapLayer) or not level.is_ancestor_of(node):
		return
	var thing := SeenThing.new(node as Node2D)
	_things.append(thing)
	_awake.append(thing)
	node.tree_exiting.connect(_forget.bind(thing), CONNECT_ONE_SHOT)


func _forget(thing: SeenThing) -> void:
	_things.erase(thing)
	_awake.erase(thing)


# tiles that only cover a room carry nobody
func _track_ground(layer: TileMapLayer) -> void:
	if not layer.collision_enabled or layer.tile_set == null or layer.tile_set.get_physics_layers_count() == 0:
		return
	for cell in layer.get_used_cells():
		_solid_cells[_cell_of(layer.to_global(layer.map_to_local(cell)))] = true


func _middle_of(node: Node2D) -> Vector2:
	return node.global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT * 0.5


func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / SolidGrid.TILE).floor())
