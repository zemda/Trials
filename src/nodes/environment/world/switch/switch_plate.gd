class_name SwitchPlate
extends Node2D

signal changed(on: bool)

const BASE: Texture2D = preload("res://assets/sprites/switch/plate_base.svg")
const TOP: Texture2D = preload("res://assets/sprites/switch/plate_top.svg")
const SENSOR := Vector2(12.0, 5.0)
const SENSOR_OFFSET := Vector2(0.0, -1.5)
const IDLE_GRAY := Color(0.55, 0.55, 0.55)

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
## Colour and glyph index, -1 derives them from the channel.
@export var symbol: int = -1
## Draw the cable to the things it drives.
@export var cable: bool = true

var _on: bool = false
var _snap: bool = false
var _player: Player = null
var _shape := RectangleShape2D.new()
var _query := PhysicsShapeQueryParameters2D.new()
var _top: Sprite2D
var _glyph: Sprite2D
var _cables: SwitchCables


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
	var base := Sprite2D.new()
	base.texture = BASE
	base.centered = false
	base.position = Vector2(-8, -3)
	add_child(base)
	_top = Sprite2D.new()
	_top.texture = TOP
	_top.centered = false
	add_child(_top)
	_glyph = Sprite2D.new()
	_glyph.texture = SwitchLink.glyph(symbol, channel)
	_glyph.centered = false
	_glyph.position = Vector2(-2, -12)
	add_child(_glyph)
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(restore)
	_paint()


func _physics_process(_delta: float) -> void:
	var pressed := _is_pressed()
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


func restore() -> void:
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


func _paint() -> void:
	var colour := SwitchLink.accent(symbol, channel)
	_top.position = Vector2(-6, -3 if not _on else -1)
	_top.modulate = colour if _on else IDLE_GRAY
	_glyph.modulate = colour if _on else colour.darkened(0.6)
