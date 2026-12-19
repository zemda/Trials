class_name SwitchPlate
extends Node2D

signal changed(on: bool)

const HOUSING: Texture2D = preload("res://assets/sprites/switch/plate_housing.svg")
const BUTTON: Texture2D = preload("res://assets/sprites/switch/plate_button.svg")
const BUTTON_DOWN: Texture2D = preload("res://assets/sprites/switch/plate_button_down.svg")
const BUTTON_HEAVY: Texture2D = preload("res://assets/sprites/switch/plate_button_heavy.svg")
const SENSOR := Vector2(12.0, 5.0)
const SENSOR_OFFSET := Vector2(0.0, -1.5)

## Channel name(s) this plate drives, comma separated.
@export var channel: String = ""
## Whether the player can press it.
@export var by_player: bool = true
## Whether hounds, assassins, spitters and other enemies can press it.
@export var by_enemies: bool = true
## Extra physics layer bits that also press it.
@export var extra_mask: int = 0
## Stays pressed after the weight leaves.
@export var latch: bool = false
## Only a slam presses it, standing on it keeps it down.
@export var heavy: bool = false
## Colour and glyph index, -1 derives them from the channel.
@export var symbol: int = -1
## Draw the cable to the things it drives.
@export var cable: bool = true

var _on: bool = false
var _snap: bool = false
var _slammed: bool = false
var _player: Player = null
var _shape := RectangleShape2D.new()
var _query := PhysicsShapeQueryParameters2D.new()
var _button: Sprite2D
var _glyph: Sprite2D
var _cables: SwitchCables
var _look: int = -1


func _init() -> void:
	process_physics_priority = -10
	add_to_group("switch_triggers")
	_shape.size = SENSOR
	_query.shape = _shape
	_query.collide_with_areas = false


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(restore):
		_player.player_death.disconnect(restore)


func _ready() -> void:
	_cables = SwitchCables.new(self)
	var housing := Sprite2D.new()
	housing.texture = HOUSING
	housing.centered = false
	housing.position = Vector2(-8, 0)
	housing.z_index = 1
	add_child(housing)
	_button = Sprite2D.new()
	_button.centered = false
	add_child(_button)
	_glyph = Sprite2D.new()
	_glyph.centered = false
	_glyph.position = Vector2(-3, 2)
	_glyph.z_index = 1
	add_child(_glyph)
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(restore)
	_paint()


func _physics_process(_delta: float) -> void:
	if _look != SwitchLink.version:
		_paint()
	var pressed := _is_pressed()
	if heavy:
		_slammed = _slammed and pressed
		pressed = _slammed
	if latch:
		pressed = pressed or _on
	if pressed != _on:
		_set_on(pressed)
	_cables.refresh(_on, cable)


func is_on() -> bool:
	return _on


func snapshot_on() -> bool:
	return _snap


func take_snapshot() -> void:
	_snap = _on and latch


func heavy_press() -> void:
	_slammed = true


func restore() -> void:
	_slammed = false
	if _on != _snap:
		_set_on(_snap)


func _is_pressed() -> bool:
	var mask := extra_mask
	if by_player and _player != null and not _player.is_dead:
		mask |= 2
	if by_enemies:
		mask |= 8
	if mask == 0:
		return false
	_query.collision_mask = mask
	_query.transform = Transform2D(0.0, global_position + SENSOR_OFFSET)
	return not get_world_2d().direct_space_state.intersect_shape(_query, 1).is_empty()


func _set_on(value: bool) -> void:
	_on = value
	_paint()
	_cables.paint(_on)
	changed.emit(_on)


func cable_start() -> Vector2:
	return global_position + Vector2(0, 8)


func _paint() -> void:
	_look = SwitchLink.version
	_glyph.texture = SwitchLink.glyph(self, symbol, channel)
	_glyph.modulate = SwitchLink.accent(self, symbol, channel) if _on else Color.WHITE
	_button.texture = BUTTON_DOWN if _on else (BUTTON_HEAVY if heavy else BUTTON)
	_button.position = Vector2(-6, -1 if _on else -4)
