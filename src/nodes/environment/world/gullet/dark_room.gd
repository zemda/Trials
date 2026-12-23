class_name DarkRoom
extends ViewQuad
## really dark: he sees what is next to him, more on a beat and when something strikes the beast

const SHADER := preload("res://nodes/environment/world/gullet/dark_room.gdshader")
const TILE := 16.0
## light of a beat: full, going, and the wet rims that stay a while, in s
const FULL := 0.3
const GONE := 0.55
const RIMS := 2.4
const RIM_LIGHT := 0.07
const FRONT_SPEED := 2400.0
const FADE := 0.4
## s until it is dark around one who comes in
const CLOSES := 0.45
const CHEST := Vector2(0.0, -16.0)

## in tiles, around the node
@export var size := Vector2i(40, 16)
## tiles left out at its lower left, where another room lies
@export var cut := Vector2i.ZERO
## tiles around it that go dark with it
@export var spread := 0.0
## tiles he sees around himself
@export var sees := 3.0
## s the light of a strike holds
@export var struck_holds := 1.4

var _struck := INF
var _dark := 0.0
var _heart: Heartbeat
var _rect: Rect2
var _player: Player:
	get:
		return GameManager.get_player()


func _init() -> void:
	super(SHADER)


func _ready() -> void:
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX - 1
	var extent := Vector2(size) * TILE
	_rect = Rect2(global_position - extent / 2.0, extent)
	_heart = Heartbeat.of(self)
	_heart.hurt.connect(_on_hurt)
	shader_material().set_shader_parameter(&"room_from", _rect.position)
	shader_material().set_shader_parameter(&"room_to", _rect.end)
	shader_material().set_shader_parameter(&"room_cut", Vector2(cut) * TILE)
	shader_material().set_shader_parameter(&"spread", spread * TILE)
	shader_material().set_shader_parameter(&"reach", sees * TILE)
	add_to_group(LevelManager.RESETS)


func _physics_process(delta: float) -> void:
	_struck += delta


func _process(delta: float) -> void:
	_dark = move_toward(_dark, 1.0 if _holds(_player.global_position + CHEST) else 0.0, delta / CLOSES)
	visible = _dark > 0.0 and (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).intersects(_rect.grow(spread * TILE))
	if not visible:
		return
	var painted := shader_material()
	painted.set_shader_parameter(&"dark", _dark)
	painted.set_shader_parameter(&"light_from", _player.global_position + CHEST)
	painted.set_shader_parameter(&"beat_light", _beat_light(_heart.age))
	painted.set_shader_parameter(&"struck_front", _struck * FRONT_SPEED if _struck < INF else 0.0)
	painted.set_shader_parameter(&"struck_light", _strike_light())


func reset() -> void:
	_struck = INF


func _holds(at: Vector2) -> bool:
	var left_out := Vector2(cut) * TILE
	return _rect.has_point(at) and (at.x > _rect.position.x + left_out.x or at.y < _rect.end.y - left_out.y)


func _beat_light(age: float) -> float:
	if age < FULL:
		return age / FULL
	if age < GONE:
		return lerpf(1.0, RIM_LIGHT, (age - FULL) / (GONE - FULL))
	return RIM_LIGHT if age < RIMS else 0.0


func _strike_light() -> float:
	return clampf(1.0 - (_struck - struck_holds) / FADE, 0.0, 1.0)


func _on_hurt(at: Vector2) -> void:
	_struck = 0.0
	shader_material().set_shader_parameter(&"struck_at", at)
