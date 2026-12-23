class_name SwitchPlate
extends Node2D

signal changed(on: bool)
signal strained
## people of stone or shades on it, never more than it needs
signal weighed(count: int)

const HOUSING: Texture2D = preload("res://assets/sprites/switch/plate_housing.svg")
const BUTTON: Texture2D = preload("res://assets/sprites/switch/plate_button.svg")
const BUTTON_DOWN: Texture2D = preload("res://assets/sprites/switch/plate_button_down.svg")
const BUTTON_HEAVY: Texture2D = preload("res://assets/sprites/switch/plate_button_heavy.svg")
const SENSOR := Vector2(12.0, 5.0)
const SENSOR_OFFSET := Vector2(0.0, -1.5)
const BUTTON_STONE: Texture2D = preload("res://assets/sprites/switch/plate_button_stone.svg")
const PRESSERS: StringName = &"plate_pressers"
## people of stone, seen or not, they have a press_rect()
const STONES: StringName = &"stone_weights"
const TILE := 16.0

## Comma separated
@export var channel: String = ""
@export var by_player: bool = true
@export var by_enemies: bool = true
@export var by_stone: bool = false
## Physics layer bits that also press it
@export var extra_mask: int = 0
## Stays pressed after the weight leaves
@export var latch: bool = false
@export_range(1, 8) var tiles: int = 1
## how many of stone or shades press it together, bodies of by_player and by_enemies need no company
@export_range(1, 6) var needs: int = 1
## Only a slam presses it, standing on it keeps it down
@export var heavy: bool = false
## Seconds the plate stays pressed after the weight leaves
@export_range(0.0, 5.0) var linger: float = 0.0
## Colour and glyph index, -1 derives them from the channel
@export var symbol: int = -1
@export var cable: bool = true
## px it gives under him when it is too stiff for him
@export var gives := 1.0

var _slammed: bool = false
var _linger_ticks: int = 0
var _weight := 0
var _sensor := SENSOR
## he stands on one that is too stiff for him
var _strained: bool = false
var _presser_groups: Array[StringName] = []
var _shape := RectangleShape2D.new()
var _query := PhysicsShapeQueryParameters2D.new()
var _button: NinePatchRect
var _glyph: Sprite2D
var _trigger: SwitchTrigger

@onready var _dress: KitDress = $KitDress


func _init() -> void:
	process_physics_priority = -10
	add_to_group(SwitchTarget.TRIGGERS)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(LevelManager.KEEPS)
	_query.shape = _shape
	_query.collide_with_areas = false


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()


func _ready() -> void:
	_sensor.x += (tiles - 1) * TILE
	_shape.size = _sensor
	if by_player:
		_presser_groups.append(PRESSERS)
	if by_stone:
		_presser_groups.append(STONES)
	for i in tiles:
		var housing := Sprite2D.new()
		housing.texture = _dress.texture(HOUSING)
		housing.centered = false
		housing.position = Vector2((i - tiles * 0.5) * TILE, 0)
		housing.z_index = 1
		add_child(housing)
	_button = NinePatchRect.new()
	_button.patch_margin_left = 2
	_button.patch_margin_right = 2
	_button.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	add_child(_button)
	_glyph = Sprite2D.new()
	_glyph.centered = false
	_glyph.position = Vector2(-3, 2)
	_glyph.z_index = 1
	add_child(_glyph)
	_trigger = SwitchTrigger.new(self, _paint, changed.emit)
	_trigger.bind(_glyph)


func _physics_process(_delta: float) -> void:
	_trigger.refresh_look()
	var pressed := _is_pressed()
	if heavy:
		_slammed = _slammed and pressed
		pressed = _slammed
	if linger > 0.0:
		_linger_ticks = roundi(linger * Engine.physics_ticks_per_second) if pressed else maxi(_linger_ticks - 1, 0)
		pressed = pressed or _linger_ticks > 0
	if latch:
		pressed = pressed or _trigger.on
	if pressed != _trigger.on:
		_trigger.set_on(pressed)
	if by_stone and not by_player:
		_strain()
	_trigger.refresh_cables(cable)


func is_on() -> bool:
	return _trigger.on if _trigger != null else false


func snapshot_on() -> bool:
	return _trigger.snap if _trigger != null else false


func keep() -> void:
	_trigger.take_snapshot(latch)


func heavy_press() -> void:
	_slammed = true


func reset() -> void:
	_slammed = false
	_linger_ticks = 0
	if _trigger.on != _trigger.snap:
		_trigger.set_on(_trigger.snap)


func cable_start() -> Vector2:
	return global_position + Vector2(0, 8)


func _is_pressed() -> bool:
	var mask := extra_mask
	if by_player and _trigger.has_player():
		mask |= 2
	if by_enemies:
		mask |= 8
	var spot := Transform2D(0.0, global_position + SENSOR_OFFSET)
	var weight := _pressers_on(Rect2(spot.origin - _sensor / 2.0, _sensor))
	if weight != _weight:
		_weight = weight
		weighed.emit(weight)
	if weight >= needs:
		return true
	if mask == 0:
		return false
	_query.collision_mask = mask
	_query.transform = spot
	return not get_world_2d().direct_space_state.intersect_shape(_query, 1).is_empty()


func _pressers_on(sensor: Rect2) -> int:
	var count := 0
	for group in _presser_groups:
		for node in get_tree().get_nodes_in_group(group):
			if sensor.intersects(node.press_rect()):
				count += 1
				if count == needs:
					return count
	return count


func _strain() -> void:
	var on_it := GameManager.get_player().body_rect().intersects(Rect2(global_position + SENSOR_OFFSET - _sensor / 2.0, _sensor))
	if on_it == _strained:
		return
	_strained = on_it
	_paint()
	if on_it and not _trigger.on:
		strained.emit()


func _picture() -> Texture2D:
	if _trigger.on:
		return MapKit.texture_for(self, &"plate_button_down", BUTTON_DOWN)
	if heavy:
		return MapKit.texture_for(self, &"plate_button_heavy", BUTTON_HEAVY)
	if by_stone:
		return MapKit.texture_for(self, &"plate_button_stone", BUTTON_STONE)
	return MapKit.texture_for(self, &"plate_button", BUTTON)


func _paint() -> void:
	_trigger.paint_glyph()
	_button.texture = _picture()
	var size := Vector2(_sensor.x, _button.texture.get_height())
	var sunk := gives if _strained else 0.0
	_button.position = Vector2(-size.x / 2.0, -1.0 if _trigger.on else sunk - size.y)
	_button.size = size
