extends Node2D

@export var anchor_scene: PackedScene


@onready var fsm: FSM = $States
@onready var hook_target_ray: RayCast2D = $TargetRay

const MAX_BEND_CHANGES_PER_FRAME := 8
const MAX_EDGE_WALK := 64
const MAX_CHAIN_LENGTH := 6
const PARTIAL_PENALTY := 100000.0
## How far a bend is moved off the tile corner so later rays do not start inside the tile.
const CORNER_PUSH := 1.5
## Hits closer than this to a ray end are the ray's own surface, not an obstruction.
const HOOK_SURFACE_REACH := 12.0
const MIN_WRAP_DISTANCE := 1.0

# Bend points between the player and the hook, oldest first, with the winding
# (sign of the cross product at the time of wrapping) that keeps each one on.
var _bends: Array[Vector2] = []
var _bend_windings: Array[int] = []
var _hook_offset := Vector2.ZERO
var _hook_position: Vector2
# Point the player is pulled toward: the newest bend, or the hook itself.
var _anchor
var hooked: bool = false
var _parent: CharacterBody2D
var _current_anchor = null

var _rope_points: Array = []
var _rope_visible: bool = false
var _rope_color: Color = Color(0.9, 0.9, 0.9)
var _rope_width: float = 4.0


func _ready() -> void:
	fsm.set_host(self)
	_parent = get_parent()
	_parent.player_death.connect(_on_player_death)
	_rope_visible = false


func _physics_process(_delta: float) -> void:
	if hooked and is_instance_valid(_current_anchor):
		_create_rope()


func _draw() -> void:
	if not _rope_visible or _rope_points.size() < 2:
		return
	var local_points := PackedVector2Array()
	for point in _rope_points:
		local_points.append(to_local(point))
	draw_polyline(local_points, _rope_color, _rope_width)
	# draw_polyline has no joins, so cap every bend to avoid notches in the corner.
	for i in range(1, local_points.size() - 1):
		draw_circle(local_points[i], _rope_width * 0.5, _rope_color)


func _on_player_death() -> void:
	cleanup_current_hook()
	fsm.change_state_to_default()


## Rope points in world space, ordered player, newest bend ... oldest bend, hook anchor.
func get_rope_points() -> PackedVector2Array:
	return PackedVector2Array(_rope_points)


func get_bend_count() -> int:
	return _bends.size()


func _create_rope() -> void:
	_hook_position = _current_anchor.global_position + _hook_offset
	_update_bends()
	_anchor = _bends[-1] if not _bends.is_empty() else _hook_position

	var points: Array = [global_position]
	for i in range(_bends.size() - 1, -1, -1):
		points.append(_bends[i])
	points.append(_hook_position)
	_rope_points = points
	queue_redraw()


## Adds and removes bends until the rope is taut around the geometry. The loop
## handles several wraps or unwraps in a frame (fast movement) and is capped.
func _update_bends() -> void:
	for i in MAX_BEND_CHANGES_PER_FRAME:
		if not (_try_unwrap() or _try_wrap()):
			return


func _previous_point(bend_index: int) -> Vector2:
	return _bends[bend_index - 1] if bend_index > 0 else _hook_position


func _winding(previous: Vector2, corner: Vector2, player_pos: Vector2) -> int:
	return signi(int(signf((corner - previous).cross(player_pos - corner))))


# The newest bend comes off once the player is back on the other side of the
# line previous -> bend and the straight line to previous is free.
func _try_unwrap() -> bool:
	if _bends.is_empty():
		return false
	var last := _bends.size() - 1
	var previous := _previous_point(last)
	var winding := _winding(previous, _bends[last], global_position)
	if winding == 0 or winding == _bend_windings[last]:
		return false
	if _segment_blocked(global_position, previous):
		return false
	_bends.remove_at(last)
	_bend_windings.remove_at(last)
	return true


# Wraps the rope around whatever blocks the line player -> newest point. One
# frame can need several corners (a wall top and its far edge, say), and a bend
# can only be appended on the player's side, so the corners are found from the
# player toward the target and then stored from the target side.
func _try_wrap() -> bool:
	var target := _bends[-1] if not _bends.is_empty() else _hook_position
	var chain: Array[Vector2] = []
	var from := global_position
	for i in MAX_CHAIN_LENGTH:
		var hit := _cast(from, target)
		if hit.is_empty():
			break
		var hit_point: Vector2 = hit.position
		# The ends sit next to a surface; touching it is not an obstruction.
		if hit_point.distance_to(target) < MIN_WRAP_DISTANCE or hit_point.distance_to(from) < MIN_WRAP_DISTANCE:
			break
		var collider: Object = hit.collider
		if not (collider is Node and (collider as Node).is_in_group("Wrappable")):
			break
		var corner := hit_point + (hit.normal as Vector2) * CORNER_PUSH
		if collider is TileMapLayer:
			var found := _find_tile_corner(collider as TileMapLayer, hit, from, target)
			if not found.is_empty():
				corner = found.position
		if corner.distance_to(target) < 1.0 or corner.distance_to(from) < 1.0:
			break
		chain.append(corner)
		from = corner
	if chain.is_empty():
		return false

	for i in range(chain.size() - 1, -1, -1):
		var previous := target if i == chain.size() - 1 else chain[i + 1]
		var next := global_position if i == 0 else chain[i - 1]
		var winding := _winding(previous, chain[i], next)
		_bends.append(chain[i])
		_bend_windings.append(winding if winding != 0 else 1)
	return true


## First Wrappable hit from `from` to `to`, or an empty dictionary.
func _cast(from: Vector2, to: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(from, to, hook_target_ray.collision_mask)
	return get_world_2d().direct_space_state.intersect_ray(query)


func _segment_blocked(from: Vector2, to: Vector2) -> bool:
	var hit := _cast(from, to)
	if hit.is_empty():
		return false
	return (hit.position as Vector2).distance_to(to) >= MIN_WRAP_DISTANCE and (hit.position as Vector2).distance_to(from) >= MIN_WRAP_DISTANCE


## Convex corner of the tile map the rope has to go around, already pushed out
## of the tile. Returns {position} or an empty dictionary when nothing fits.
func _find_tile_corner(layer: TileMapLayer, hit: Dictionary, from: Vector2, to: Vector2) -> Dictionary:
	var hit_point: Vector2 = hit.position
	var normal: Vector2 = hit.normal
	var cell := layer.local_to_map(layer.to_local(hit_point - normal))
	if layer.get_cell_source_id(cell) == -1:
		return {}

	# Vertices are grid corners: vertex (x, y) touches cells (x-1..x, y-1..y).
	var candidates := {}
	for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var vertex: Vector2i = cell + corner
		_collect_corners(layer, vertex, candidates)

	var best := {}
	var best_score := INF
	for vertex in candidates:
		var corner_pos := _vertex_position(layer, vertex, candidates[vertex])
		if corner_pos.distance_to(from) < 1.0 or corner_pos.distance_to(to) < 1.0:
			continue
		if _segment_blocked(from, corner_pos):
			continue
		var score := from.distance_to(corner_pos) + corner_pos.distance_to(to)
		# A corner that does not see the target yet still helps: the next link of
		# the chain continues from it. Fully visible corners always win.
		if _segment_blocked(corner_pos, to):
			score += PARTIAL_PENALTY
		if score < best_score:
			best_score = score
			best = {"position": corner_pos}
	return best


## Adds the convex corner reached from `vertex` to `candidates` (vertex ->
## outward direction in tile map space). A vertex on a flat face is walked along
## the face in both directions until the face ends.
func _collect_corners(layer: TileMapLayer, vertex: Vector2i, candidates: Dictionary) -> void:
	var solid_count := _solid_around(layer, vertex)
	if solid_count == 1:
		candidates[vertex] = _outward_direction(layer, vertex)
		return
	if solid_count != 2:
		return
	var axis := _face_axis(layer, vertex)
	if axis == Vector2i.ZERO:
		return
	for direction in [axis, -axis]:
		var walker: Vector2i = vertex
		for step in MAX_EDGE_WALK:
			walker += direction
			var count := _solid_around(layer, walker)
			if count == 1:
				candidates[walker] = _outward_direction(layer, walker)
				break
			if count != 2 or _face_axis(layer, walker) != axis:
				break


func _is_solid(layer: TileMapLayer, cell: Vector2i) -> bool:
	return layer.get_cell_source_id(cell) != -1


func _solid_around(layer: TileMapLayer, vertex: Vector2i) -> int:
	var count := 0
	for offset in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		if _is_solid(layer, vertex + offset):
			count += 1
	return count


## Grid direction of the straight face through a vertex with two solid cells,
## or ZERO when the two cells are diagonal.
func _face_axis(layer: TileMapLayer, vertex: Vector2i) -> Vector2i:
	var top_left := _is_solid(layer, vertex + Vector2i(-1, -1))
	var top_right := _is_solid(layer, vertex + Vector2i(0, -1))
	var bottom_left := _is_solid(layer, vertex + Vector2i(-1, 0))
	var bottom_right := _is_solid(layer, vertex)
	if top_left == top_right and bottom_left == bottom_right:
		return Vector2i(1, 0)
	if top_left == bottom_left and top_right == bottom_right:
		return Vector2i(0, 1)
	return Vector2i.ZERO


## Diagonal pointing from the single solid cell around a vertex away from it.
func _outward_direction(layer: TileMapLayer, vertex: Vector2i) -> Vector2i:
	for offset in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		if _is_solid(layer, vertex + offset):
			# A cell at offset (-1,-1) lies up-left of the vertex, so out is down-right.
			return -offset * 2 - Vector2i(1, 1)
	return Vector2i.ZERO


func _vertex_position(layer: TileMapLayer, vertex: Vector2i, outward: Vector2i) -> Vector2:
	var half := Vector2(layer.tile_set.tile_size) * 0.5
	var local := layer.map_to_local(vertex) - half
	var push := Vector2(outward).normalized() * CORNER_PUSH
	return layer.to_global(local) + layer.global_transform.basis_xform(push)


func apply_grapple_physics(delta: float) -> void:
	# claude help slop
	const DESIRED_RADIAL_SPEED = 400
	const RADIAL_ACCEL_FACTOR = 0.9
	const INITIAL_SWING_SPEED = 100
	const SWING_FORCE_MULTIPLIER = 70
	const MAX_VELOCITY = Vector2(200, 200)

	var to_center = _anchor - _parent.global_position
	var distance = to_center.length()
	if distance < 1:
		_parent.velocity = Vector2.ZERO
		return

	var dir = to_center / distance
	var radial_vel = _parent.velocity.dot(dir)
	var tangential_vel = _parent.velocity - dir * radial_vel

	if tangential_vel == Vector2.ZERO:
		tangential_vel = Vector2(dir.x, -dir.y) * INITIAL_SWING_SPEED
	var input_axis = Input.get_axis("move_left", "move_right")
	if input_axis == 0:
		input_axis = sign(dir.x)
	tangential_vel += Vector2(dir.x, -dir.y) * input_axis * SWING_FORCE_MULTIPLIER * delta
	var radial_accel = (DESIRED_RADIAL_SPEED - radial_vel) * RADIAL_ACCEL_FACTOR * delta
	_parent.velocity = dir * radial_vel + tangential_vel + dir * radial_accel
	_parent.velocity = _parent.velocity.clamp(-MAX_VELOCITY,MAX_VELOCITY)
	_parent.move_and_slide()


func create_hook(start_pos: Vector2, target_pos: Vector2) -> void:	
	_current_anchor = anchor_scene.instantiate()
	
	var root_node = get_tree().get_root()
	root_node.add_child(_current_anchor)
	
	var aim_direction = (target_pos - start_pos).normalized()
	hook_target_ray.target_position = aim_direction * 500
	hook_target_ray.force_raycast_update()
	
	var final_target_pos
	if hook_target_ray.is_colliding():
		final_target_pos = hook_target_ray.get_collision_point()
	else:
		final_target_pos = start_pos + aim_direction * 500
	
	_current_anchor.hit_hookable.connect(_on_hit_hookable)
	_current_anchor.failed.connect(_on_hook_failed)
	
	_current_anchor.shoot(start_pos, final_target_pos)


func _on_hit_hookable(_position: Vector2, _collider: Node2D) -> void:
	hooked = true
	_rope_visible = true
	_hook_offset = _surface_offset(_current_anchor.global_position)
	_hook_position = _current_anchor.global_position + _hook_offset
	_anchor = _hook_position


# The anchor can stop a few px inside the surface it hit. Measured once at
# landing: the first surface met on the way from the player is where the rope
# really ends, as long as it is within reach of the anchor. Without this the
# rope's last segment would be "blocked" by the very face it is attached to.
func _surface_offset(anchor_pos: Vector2) -> Vector2:
	var direction := (anchor_pos - global_position).normalized()
	var hit := _cast(global_position, anchor_pos + direction * HOOK_SURFACE_REACH)
	if hit.is_empty():
		return Vector2.ZERO
	var offset := (hit.position as Vector2) - anchor_pos
	return offset if offset.length() <= HOOK_SURFACE_REACH else Vector2.ZERO


func _on_hook_failed() -> void:
	_current_anchor = null


func cleanup_current_hook() -> void:
	if _current_anchor:
		if is_instance_valid(_current_anchor):
			if _current_anchor.hit_hookable.is_connected(_on_hit_hookable):
				_current_anchor.hit_hookable.disconnect(_on_hit_hookable)
			if _current_anchor.failed.is_connected(_on_hook_failed):
				_current_anchor.failed.disconnect(_on_hook_failed)
			
			_current_anchor.queue_free()
		
	_current_anchor = null
	_rope_visible = false
	_rope_points.clear()
	_bends.clear()
	_bend_windings.clear()
	_hook_offset = Vector2.ZERO
	_anchor = null
	hooked = false


func is_hooked() -> bool:
	return hooked
