class_name Tide
extends Node2D

signal started

enum State { IDLE, WAITING, RESETTING, DELAY, RISING }

const CHURN_FRAMES := 4
const CATCH_TEXTURE: Texture2D = preload("res://assets/sprites/world/tide/tide_catch.svg")
const CATCH_FRAMES := 6
const CATCH_FPS := 13.0

## World y the player must rise above to start the tide.
@export var start_height: float = 0.0
@export var start_on_ready: bool = false
## Rise speed in px/s.
@export var speed: float = 40.0
## World y where the surface stops.
@export var stop_height: float = -100000.0
## Maximum distance the surface may trail below the player's feet, 0 disables. Never smaller than reset_gap.
@export var max_gap: float = 0.0
@export var catch_up_speed: float = 400.0
## Distance below the respawn point the surface drops to after a death.
@export var reset_gap: float = 220.0
@export var restart_delay: float = 1.0
@export var margin: float = 1200.0
## Gap in px between the surface and the feet where the crest starts to churn.
@export var warn_gap: float = 160.0

@onready var _visual: ColorRect = $Visual

var _state := State.WAITING
var _surface := 0.0
var _origin_y := 0.0
var _speed := 0.0
var _timer := 0.0
var _pause_left := 0.0
var _player: Player
var _level: Node
var _material: ShaderMaterial
var _clock := 0.0
var _scroll := Vector3.ZERO
var _bubbles := Vector2.ZERO
var _crest_frame := 0.0
var _splash_frame := 0.0
var _alert := 0.0
var _calm := 0.0
var _surge := 0.0
var _held := false
var _catch := RID()
var _catch_at := Vector2.ZERO
var _catch_time := -1.0


func _ready() -> void:
	add_to_group("tide")
	_material = _visual.material.duplicate() as ShaderMaterial
	_visual.material = _material
	_origin_y = global_position.y
	_surface = _origin_y
	_speed = speed
	_fit_visual()
	_apply_surface()
	visible = false
	_state = State.IDLE
	var parent := get_parent()
	if parent and not parent.is_node_ready():
		await parent.ready
	_level = parent
	_build_mask()
	_player = GameManager.get_player()
	if _player:
		_player.player_death.connect(_on_player_death)
	_state = State.WAITING
	if start_on_ready:
		start()


func surface_y() -> float:
	return _surface


func is_running() -> bool:
	return _state == State.RISING or _state == State.DELAY


func start() -> void:
	if is_running():
		return
	_state = State.RISING
	_speed = speed
	_pause_left = 0.0
	visible = true
	_apply_surface(true)
	started.emit()


func stop() -> void:
	_state = State.IDLE
	_surface = _origin_y
	visible = false
	_apply_surface(true)


func set_speed(value: float) -> void:
	_speed = value


func pause_for(seconds: float) -> void:
	_pause_left = maxf(_pause_left, seconds)


func _physics_process(delta: float) -> void:
	if _player == null or _state == State.IDLE or _player.is_dead or _level_busy():
		return
	var feet := _player.global_position.y
	match _state:
		State.WAITING:
			if feet < start_height:
				start()
		State.RESETTING:
			_finish_reset(feet)
		State.DELAY:
			_surface = maxf(_surface, feet + reset_gap)
			_timer -= delta
			if _timer <= 0.0:
				_state = State.RISING
			_apply_surface()
		State.RISING:
			_rise(delta, feet)
			if feet >= _surface:
				_state = State.RESETTING
				_show_catch(Vector2(_player.global_position.x, _surface))
				_player.die()


func _rise(delta: float, feet: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
	elif _surface > stop_height:
		var step := _speed * delta
		if max_gap > 0.0:
			var excess := _surface - (feet + maxf(max_gap, reset_gap))
			step = maxf(step, minf(excess, catch_up_speed * delta))
		_surface = maxf(_surface - step, stop_height)
	_apply_surface()


func _finish_reset(feet: float) -> void:
	if not start_on_ready and feet >= start_height:
		_state = State.WAITING
		_surface = _origin_y
		visible = false
		_apply_surface(true)
		return
	_surface = maxf(maxf(_respawn_y(), feet) + reset_gap, stop_height)
	_timer = restart_delay
	_state = State.DELAY
	visible = true
	_apply_surface(true)


func _respawn_y() -> float:
	var checkpoint = _level.get("_current_checkpoint")
	if checkpoint != null:
		var node := _level.get_node_or_null(checkpoint) as Node2D
		if node:
			return node.global_position.y
	var start_point = _level.get("player_start_point")
	return start_point.global_position.y if start_point else _player.global_position.y


func _level_busy() -> bool:
	return _level != null and _level.get("_is_recreating_nodes") == true


func _on_player_death() -> void:
	_state = State.RESETTING if _state != State.IDLE else State.IDLE
	_speed = speed
	_pause_left = 0.0


func _apply_surface(teleport: bool = false) -> void:
	global_position.y = _surface
	if teleport:
		reset_physics_interpolation()


func _fit_visual() -> void:
	var level := get_parent()
	var left: float = level.get("camera_limit_left") if level and level.get("camera_limit_left") != null else 0.0
	var right: float = level.get("camera_limit_right") if level and level.get("camera_limit_right") != null else 10000.0
	left -= margin
	right += margin
	_visual.position = Vector2(left - global_position.x, -90.0)
	_visual.size = Vector2(right - left, 9000.0)
	_material.set_shader_parameter("edge_offset", -_visual.position.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _catch.is_valid():
		RenderingServer.free_rid(_catch)


func _process(delta: float) -> void:
	_update_catch(delta)
	if not visible:
		return
	var gap := INF
	if _player and not _player.is_dead and _state == State.RISING:
		gap = _surface - _player.global_position.y
	var held := _state == State.DELAY or _pause_left > 0.0 or _surface <= stop_height
	if _held and not held:
		_surge = 1.0
	_held = held
	var near := clampf((warn_gap - gap) / maxf(warn_gap - 24.0, 1.0), 0.0, 1.0)
	_alert = lerpf(near, _alert, exp(-6.0 * delta))
	_calm = lerpf(1.0 if held else 0.0, _calm, exp(-8.0 * delta))
	_surge *= exp(-5.0 * delta)
	var pace := 1.0 - _calm
	_clock += delta
	_scroll += Vector3(lerpf(14.0, 34.0, _alert) * pace, -lerpf(6.0, 16.0, _alert) * pace, 3.0) * delta
	_bubbles += Vector2(9.0, 5.0) * delta
	_crest_frame = fmod(_crest_frame + lerpf(5.0, 12.0, _alert) * pace * delta, CHURN_FRAMES)
	_splash_frame += lerpf(8.0, 13.0, _alert) * delta
	_material.set_shader_parameter("clock", _clock)
	_material.set_shader_parameter("scroll", _scroll.floor())
	_material.set_shader_parameter("rise", _bubbles.floor())
	_material.set_shader_parameter("crest_frame", float(CHURN_FRAMES) if _calm > 0.5 else floorf(_crest_frame))
	_material.set_shader_parameter("splash_frame", floorf(_splash_frame))
	_material.set_shader_parameter("alert", _alert)
	_material.set_shader_parameter("calm", _calm)
	_material.set_shader_parameter("surge", _surge)
	_material.set_shader_parameter("spray_chance", clampf(lerpf(0.12, 0.6, _alert) * pace + _surge, 0.0, 1.0))


func _show_catch(at: Vector2) -> void:
	if not _catch.is_valid():
		_catch = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_z_index(_catch, z_index + 1)
	RenderingServer.canvas_item_set_parent(_catch, get_parent().get_canvas_item())
	_catch_at = at.floor() - Vector2(CATCH_TEXTURE.get_width() / float(CATCH_FRAMES) / 2.0, CATCH_TEXTURE.get_height() - 1.0)
	_catch_time = 0.0
	_draw_catch(0)


func _update_catch(delta: float) -> void:
	if _catch_time < 0.0:
		return
	_catch_time += delta
	var frame := int(_catch_time * CATCH_FPS)
	if frame >= CATCH_FRAMES:
		_catch_time = -1.0
		RenderingServer.canvas_item_clear(_catch)
		return
	_draw_catch(frame)


func _draw_catch(frame: int) -> void:
	var size := Vector2(CATCH_TEXTURE.get_width() / float(CATCH_FRAMES), CATCH_TEXTURE.get_height())
	RenderingServer.canvas_item_clear(_catch)
	RenderingServer.canvas_item_add_texture_rect_region(_catch, Rect2(_catch_at, size), CATCH_TEXTURE.get_rid(), Rect2(Vector2(size.x * frame, 0.0), size))


func _build_mask() -> void:
	var layers: Array[TileMapLayer] = []
	if _level:
		for node in _level.find_children("*", "TileMapLayer", true, false):
			var layer := node as TileMapLayer
			if layer.tile_set and layer.tile_set.get_physics_layers_count() > 0 and (layers.is_empty() or layer.global_position == layers[0].global_position):
				layers.append(layer)
	var rect := Rect2i()
	for layer in layers:
		rect = layer.get_used_rect() if rect.size == Vector2i.ZERO else rect.merge(layer.get_used_rect())
	var bytes := PackedByteArray()
	bytes.resize(maxi(rect.size.x * rect.size.y, 1))
	for layer in layers:
		for cell in _solid_cells(layer):
			var at := cell - rect.position
			bytes[at.y * rect.size.x + at.x] = 255
	var image := Image.create_from_data(maxi(rect.size.x, 1), maxi(rect.size.y, 1), false, Image.FORMAT_R8, bytes)
	var cell_size := 16.0
	var origin := Vector2.ZERO
	if not layers.is_empty():
		cell_size = layers[0].tile_set.tile_size.x
		origin = layers[0].global_position + Vector2(rect.position) * cell_size
	_material.set_shader_parameter("solid_mask", ImageTexture.create_from_image(image))
	_material.set_shader_parameter("mask_origin", origin)
	_material.set_shader_parameter("cell_size", cell_size)


func _solid_cells(layer: TileMapLayer) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var tile_set := layer.tile_set
	var full := Vector2(tile_set.tile_size)
	for index in tile_set.get_source_count():
		var source_id := tile_set.get_source_id(index)
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if source == null:
			continue
		for tile in source.get_tiles_count():
			var coords := source.get_tile_id(tile)
			var data := source.get_tile_data(coords, 0)
			if data.get_collision_polygons_count(0) == 0:
				continue
			var points := data.get_collision_polygon_points(0, 0)
			var box := Rect2(points[0], Vector2.ZERO)
			for point in points:
				box = box.expand(point)
			if points.size() == 4 and box.size.is_equal_approx(full):
				cells.append_array(layer.get_used_cells_by_id(source_id, coords))
	return cells
