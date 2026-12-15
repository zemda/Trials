class_name SwitchBarrier
extends StaticBody2D

signal moved(length: int)

enum Dir { DOWN, RIGHT, UP, LEFT }

const GATE_TILE: Texture2D = preload("res://assets/sprites/switch/gate_tile.svg")
const BRIDGE_TILE: Texture2D = preload("res://assets/sprites/switch/bridge_tile.svg")
const LIP_H: Texture2D = preload("res://assets/sprites/switch/gate_lip.svg")
const LIP_V: Texture2D = preload("res://assets/sprites/switch/gate_lip_v.svg")
const HOUSING: Texture2D = preload("res://assets/sprites/switch/gate_housing.svg")
const BODY_MASK := 2 | 8
const GLYPH_OFFSETS: Array[Vector2] = [Vector2(6, -1), Vector2(-1, 6), Vector2(6, 13), Vector2(13, 6)]

## Channel name(s) that drive this barrier, comma separated.
@export var channel: String = ""
## ANY opens when one source is on, ALL needs every source on.
@export_enum("ANY", "ALL") var logic: int = 0
## Flip the result of the sources.
@export var invert: bool = false
## Length in tiles along the direction.
@export var tiles: int = 3
## Size across, in tiles.
@export var width: int = 1
## Size across in pixels, 0 uses width * 16.
@export var thickness: int = 0
@export_enum("DOWN", "RIGHT", "UP", "LEFT") var direction: int = 0
## Ticks per tile of motion.
@export var step_ticks: int = 8
## False is a gate that is closed when off, true is a bridge that is extended when on.
@export var extends_when_on: bool = false
## Colour and glyph index, -1 derives them from the channel.
@export var symbol: int = -1

var _input: SwitchInput
var _len: int = 0
var _max: int = 0
var _across: int = 16
var _snap_wanted: bool = false
var _first: bool = true
var _nav_last: bool = false
var _player: Player = null
var _shape := RectangleShape2D.new()
var _collision: CollisionShape2D
var _body := Sprite2D.new()
var _lip := Sprite2D.new()
var _glyph := Sprite2D.new()
var _query := PhysicsShapeQueryParameters2D.new()
var _query_shape := RectangleShape2D.new()


func _init() -> void:
	process_physics_priority = 10
	collision_layer = 1
	collision_mask = 0
	add_to_group("switch_driven")
	add_to_group("nav_blockers")
	_query.shape = _query_shape
	_query.collision_mask = BODY_MASK


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(restore):
		_player.player_death.disconnect(restore)
	if _nav_last:
		_nav_last = false
		_rebuild_nav.call_deferred()


func _ready() -> void:
	_input = SwitchInput.new(self)
	_input.channel = channel
	_input.all = logic == 1
	_input.invert = invert
	_max = maxi(1, tiles) * maxi(1, step_ticks)
	_across = thickness if thickness > 0 else maxi(1, width) * 16
	_collision = CollisionShape2D.new()
	_collision.shape = _shape
	add_child(_collision)
	_body.centered = false
	_body.region_enabled = true
	_body.texture = BRIDGE_TILE if extends_when_on else GATE_TILE
	_body.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_body)
	_lip.centered = false
	_lip.region_enabled = true
	_lip.texture = LIP_H if direction % 2 == 0 else LIP_V
	_lip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_lip)
	_add_housing()
	_glyph.texture = SwitchLink.glyph(symbol, channel)
	_glyph.centered = false
	_glyph.position = GLYPH_OFFSETS[direction]
	add_child(_glyph)
	_len = 0 if extends_when_on else _max
	_apply_length()
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(restore)


func _physics_process(_delta: float) -> void:
	var want := _input.wanted()
	var goal := _max if want == extends_when_on else 0
	if _first:
		_first = false
		_snap_wanted = _input.snapshot()
		_set_length(goal)
	elif _len < goal:
		if not _blocked(_len + 1):
			_set_length(_len + 1)
	elif _len > goal:
		_set_length(_len - 1)
	_update_nav()
	_paint(want)


func is_open() -> bool:
	return _len == (_max if extends_when_on else 0)


func is_moving() -> bool:
	return _len != 0 and _len != _max


func length_px() -> float:
	return _len * 16.0 / maxi(1, step_ticks)


func take_snapshot() -> void:
	if _input != null:
		_snap_wanted = _input.snapshot()


func restore() -> void:
	if _input == null:
		return
	_set_length(_max if _snap_wanted == extends_when_on else 0)
	_update_nav()
	_paint(_snap_wanted)


func cable_anchor() -> Vector2:
	return to_global(Vector2(8, 8))


func nav_cells(tile_map: TileMapLayer) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if extends_when_on or _len == 0:
		return out
	for i in tiles:
		for j in maxi(1, width):
			var offset := Vector2(j * 16 + 8, i * 16 + 8)
			match direction:
				Dir.RIGHT:
					offset = Vector2(i * 16 + 8, j * 16 + 8)
				Dir.UP:
					offset = Vector2(j * 16 + 8, 8 - i * 16)
				Dir.LEFT:
					offset = Vector2(8 - i * 16, j * 16 + 8)
			out.append(tile_map.local_to_map(tile_map.to_local(to_global(offset))))
	return out


func _rect(length: int) -> Rect2:
	var px := length * 16.0 / maxi(1, step_ticks)
	match direction:
		Dir.RIGHT:
			return Rect2(0, 0, px, _across)
		Dir.UP:
			return Rect2(0, 16 - px, _across, px)
		Dir.LEFT:
			return Rect2(16 - px, 0, px, _across)
	return Rect2(0, 0, _across, px)


func _blocked(next_length: int) -> bool:
	var whole := _rect(next_length)
	var old := _rect(next_length - 1)
	var strip := whole
	match direction:
		Dir.DOWN:
			strip = Rect2(0, old.end.y, whole.size.x, whole.end.y - old.end.y)
		Dir.RIGHT:
			strip = Rect2(old.end.x, 0, whole.end.x - old.end.x, whole.size.y)
		Dir.UP:
			strip = Rect2(0, whole.position.y, whole.size.x, old.position.y - whole.position.y)
		Dir.LEFT:
			strip = Rect2(whole.position.x, 0, old.position.x - whole.position.x, whole.size.y)
	strip = strip.grow(-0.25)
	_query_shape.size = strip.size
	_query.transform = Transform2D(0.0, to_global(strip.get_center()))
	return not get_world_2d().direct_space_state.intersect_shape(_query, 1).is_empty()


func _set_length(value: int) -> void:
	if value == _len:
		return
	_len = value
	_apply_length()
	moved.emit(_len)


func _apply_length() -> void:
	var rect := _rect(_len)
	_collision.set_deferred("disabled", _len == 0)
	_shape.size = rect.size if _len > 0 else Vector2.ONE
	_collision.position = rect.get_center()
	_body.visible = _len > 0
	_lip.visible = _len > 0 and not extends_when_on
	if _len == 0:
		return
	var phase := Vector2.ZERO
	if direction == Dir.UP:
		phase.y = fposmod(-rect.size.y, 16.0)
	elif direction == Dir.LEFT:
		phase.x = fposmod(-rect.size.x, 16.0)
	_body.position = rect.position
	_body.region_rect = Rect2(phase, rect.size)
	var lip_size := Vector2(rect.size.x, 2.0) if direction % 2 == 0 else Vector2(2.0, rect.size.y)
	var lip_pos := rect.position
	if direction == Dir.DOWN:
		lip_pos = Vector2(0, rect.end.y - 2.0)
	elif direction == Dir.RIGHT:
		lip_pos = Vector2(rect.end.x - 2.0, 0)
	_lip.position = lip_pos
	_lip.region_rect = Rect2(Vector2.ZERO, lip_size)


func _add_housing() -> void:
	if extends_when_on:
		return
	for i in maxi(1, width):
		var sprite := Sprite2D.new()
		sprite.texture = HOUSING
		var a := i * 16 + 8.0
		match direction:
			Dir.DOWN:
				sprite.position = Vector2(a, 0.5)
			Dir.RIGHT:
				sprite.position = Vector2(0.5, a)
				sprite.rotation = -PI / 2.0
			Dir.UP:
				sprite.position = Vector2(a, 15.5)
				sprite.rotation = PI
			Dir.LEFT:
				sprite.position = Vector2(15.5, a)
				sprite.rotation = PI / 2.0
		add_child(sprite)


func _paint(want: bool) -> void:
	var colour := SwitchLink.accent(symbol, channel)
	var goal_len := _max if want == extends_when_on else 0
	if _len != goal_len:
		var blink := (Engine.get_physics_frames() >> 3) % 2 == 0
		_glyph.modulate = colour if blink else colour.darkened(0.6)
	else:
		_glyph.modulate = colour if want else colour.darkened(0.6)


func _update_nav() -> void:
	var blocked := not extends_when_on and _len > 0
	if blocked != _nav_last:
		_nav_last = blocked
		_rebuild_nav()


static var _rebuild_tick := -1


func _rebuild_nav() -> void:
	var tick := Engine.get_physics_frames()
	if not is_inside_tree() or _rebuild_tick == tick:
		return
	_rebuild_tick = tick
	_rebuild_now.call_deferred()


func _rebuild_now() -> void:
	if not is_inside_tree():
		return
	var world := get_world_2d()
	for manager in get_tree().get_nodes_in_group("pathfinder_managers"):
		if manager.tile_map != null and manager.tile_map.get_world_2d() == world:
			manager.update_pathfinder()
