class_name Rope
extends Node2D

const GROUP := &"ropes"
const GRIP_HEIGHT := 15.0
const LINK_TEXTURE := preload("res://assets/sprites/player/hook/link.png")
const LINK_SPRITE_OFFSET := Vector2(-0.5, 4.0)
const LONG_ROPE_LINKS := 10
const REACH_GLOW := Color(0.55, 1.0, 0.8)
const REACH_GLOW_TIME := 0.1
const REACH_GLOW_OFFSETS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
## a dark edge either side of the links, so the rope reads over the white player it hangs in front of
const EDGE_OFFSETS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT]

@export_range(1, 100) var segment_count: int = 5
@export_range(1.0, 100.0) var segment_spacing: float = 6.0
@export var settings: RopeSettings

var _swing: RopeSwing
var _solver: RopeSolver
var _drawn_from := PackedVector2Array()
var _drawn_from_tick := -1
var _reach_glow := 0.0
var _link_texture: Texture2D = LINK_TEXTURE


func _ready() -> void:
	add_to_group(GROUP)
	_link_texture = MapKit.texture_for(self, &"chain_link", LINK_TEXTURE)
	if settings == null:
		settings = RopeSettings.new()
	_swing = RopeSwing.new(self)
	if is_long():
		_solver = LongRopeSolver.new(self, _swing)
	else:
		_solver = ShortRopeSolver.new(self, _swing)


func _physics_process(delta: float) -> void:
	if is_held() and not is_instance_valid(_swing.holder):
		_swing.let_go()
	_update_reach_glow(delta)
	_solver.wake_if_wind_changed()
	# a held rope is stepped by swing() once the player has moved
	if is_held() or _solver.asleep:
		return
	_step(delta)
	_solver.update_sleep(delta)
	queue_redraw()


func _process(_delta: float) -> void:
	if is_physics_interpolated_and_enabled() and _drawn_from_tick >= Engine.get_physics_frames() - 1:
		queue_redraw()


func _draw() -> void:
	var points := _shown_points()
	if _reach_glow > 0.0:
		var glow := Color(REACH_GLOW, 0.7 * _reach_glow)
		for shift in REACH_GLOW_OFFSETS:
			_draw_links(points, shift, glow)
	for shift in EDGE_OFFSETS:
		_draw_links(points, shift, Color.BLACK)
	_draw_links(points, Vector2.ZERO, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _draw_links(points: PackedVector2Array, shift: Vector2, colour: Color) -> void:
	var half_size := _link_texture.get_size() / 2.0
	for i in segment_count:
		var start := to_local(points[i])
		var link := to_local(points[i + 1]) - start
		var angle := 0.0 if link.is_zero_approx() else link.angle() - PI / 2.0
		draw_set_transform(start + LINK_SPRITE_OFFSET.rotated(angle), angle + PI)
		draw_texture(_link_texture, -half_size + shift, colour)


func _update_reach_glow(delta: float) -> void:
	var target := 1.0 if not is_held() and _player_in_reach() else 0.0
	if is_equal_approx(_reach_glow, target):
		return
	_reach_glow = move_toward(_reach_glow, target, delta / REACH_GLOW_TIME)
	queue_redraw()


func _player_in_reach() -> bool:
	var player := get_tree().get_first_node_in_group(&"Player") as Player
	if player == null or player.is_dead:
		return false
	var reach := segment_count * segment_spacing + 64.0
	if player.global_position.distance_squared_to(_solver.points[0]) > reach * reach:
		return false
	return is_in_reach(player)


func _shown_points() -> PackedVector2Array:
	var points := _solver.points
	if not is_physics_interpolated_and_enabled() or _drawn_from_tick != Engine.get_physics_frames():
		return points
	var fraction := Engine.get_physics_interpolation_fraction()
	var shown := PackedVector2Array()
	shown.resize(points.size())
	for i in points.size():
		shown[i] = _drawn_from[i].lerp(points[i], fraction)
	return shown


static func find_in_reach(player: Player) -> Rope:
	var nearest: Rope = null
	var nearest_distance := INF
	for node in player.get_tree().get_nodes_in_group(GROUP):
		var rope := node as Rope
		if rope == null or rope.is_held() or not rope.is_in_reach(player):
			continue
		var distance := rope._solver.distance_to(hands_of(player))
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = rope
	return nearest


static func hands_of(player: Player) -> Vector2:
	return player.global_position + Vector2(0.0, -GRIP_HEIGHT)


func is_in_reach(player: Player) -> bool:
	if min_held_length() > max_held_length():
		return false
	var body := player.body_rect()
	var radius_squared := settings.grab_radius * settings.grab_radius
	for i in segment_count:
		var centre := _link_centre(i)
		if centre.clamp(body.position, body.end).distance_squared_to(centre) <= radius_squared:
			return true
	return false


func is_held() -> bool:
	return _swing.holder != null


func is_taut() -> bool:
	return _swing.taut


func held_length() -> float:
	return _swing.held_length


func held_link() -> int:
	return clampi(floori(_swing.held_length / segment_spacing), 0, segment_count)


func min_held_length() -> float:
	return settings.top_grip_link * segment_spacing


func max_held_length() -> float:
	return (segment_count - 1) * segment_spacing


func swing_gravity(player: Player) -> Vector2:
	return player.get_gravity() * player.movement_data.gravity_scale * settings.gravity_scale


func grab(player: Player) -> void:
	_solver.wake()
	_swing.grab(player, clampf(_solver.nearest_length(hands_of(player)), min_held_length(), max_held_length()))
	_solver.start_holding()


func swing(input_axis: float, climb_axis: float, delta: float) -> Vector2:
	var velocity := _swing.swing(input_axis, climb_axis, delta)
	_step(delta)
	queue_redraw()
	return velocity


func jump_impulse(swing_velocity: Vector2) -> Vector2:
	var forward := clampf(swing_velocity.x * settings.jump_forward_gain,
			-settings.jump_forward_max, settings.jump_forward_max)
	return Vector2(forward, -settings.jump_up_speed)


func let_go() -> void:
	_swing.let_go()
	_solver.wake()


# anchor first
func bend_points() -> PackedVector2Array:
	return _swing.bends.points()


## the corner the held part hangs from, INF when it hangs free
func corner_above() -> Vector2:
	return _swing.bends.pivot(Vector2.INF)


func point_positions() -> PackedVector2Array:
	return _solver.points.duplicate()


func point_at(link: int) -> Vector2:
	return _solver.points[link]


func max_link_error(free_only := false) -> float:
	return _solver.max_link_error(free_only)


func held_path() -> PackedVector2Array:
	return _swing.held_path()


func wrapped_length() -> float:
	return _swing.bends.wrapped_length()


func is_asleep() -> bool:
	return _solver.asleep


func nudge(per_tick: PackedVector2Array) -> void:
	_solver.nudge(per_tick)


func is_long() -> bool:
	return segment_count > LONG_ROPE_LINKS


func _step(delta: float) -> void:
	if _drawn_from_tick != Engine.get_physics_frames():
		_drawn_from = _solver.points.duplicate()
		_drawn_from_tick = Engine.get_physics_frames()
	_solver.step(delta)


func _link_centre(link: int) -> Vector2:
	var points := _solver.points
	var span := points[link + 1] - points[link]
	var angle := 0.0 if span.is_zero_approx() else span.angle() - PI / 2.0
	return points[link] + LINK_SPRITE_OFFSET.rotated(angle)
