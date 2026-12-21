class_name SwitchTarget
extends StaticBody2D

signal changed(on: bool)

enum Mode { TOGGLE, LATCH, TIMED }

const RING: Texture2D = preload("res://assets/sprites/switch/target_ring.svg")
const STRUCK: Texture2D = preload("res://assets/sprites/switch/target_struck.svg")
const RAYS: Texture2D = preload("res://assets/sprites/switch/target_rays.svg")
const TIMER: Texture2D = preload("res://assets/sprites/switch/target_timer.svg")
const TIMER_STEPS := 12
const CHAIN_MOUNT := preload("res://nodes/environment/shared/master_chain/mount/ChainMount.tscn")
const DEBOUNCE_TICKS := 15
const STRUCK_TICKS := 8

## Comma separated
@export var channel: String = ""
@export_enum("TOGGLE", "LATCH", "TIMED") var mode: int = 0
@export var duration: float = 4.0
@export var by_projectile: bool = true
@export var by_dash: bool = true
@export var by_blast: bool = true
@export var by_hook: bool = true
@export var by_stalactite: bool = true
## Enemies see and aim through it, so their shots and dashes can be lured into it
@export var see_through: bool = true
## Colour and glyph index, -1 derives them from the channel
@export var symbol: int = -1
@export var cable: bool = true
## Hangs from the block above on a rod, or from an anchor block in open air
@export var hung: bool = false

static var _clear_by_world: Dictionary = {}
static var _clear_version := -1

var _left: int = 0
var _total: int = 1
var _cool: int = 0
var _struck: int = 0
var _ring: Sprite2D
var _glyph: Sprite2D
var _halo: Sprite2D
var _trigger: SwitchTrigger


func _init() -> void:
	process_physics_priority = -10
	collision_layer = 1
	collision_mask = 0
	add_to_group("switch_targets")
	add_to_group("switch_triggers")


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	if _trigger != null:
		_trigger.unbind()
	else:
		SwitchLink.bump()


func _ready() -> void:
	_total = maxi(1, roundi(duration * Engine.physics_ticks_per_second))
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 14)
	shape.shape = rect
	add_child(shape)
	_halo = Sprite2D.new()
	if mode == Mode.TIMED:
		_halo.texture = TIMER
		_halo.hframes = TIMER_STEPS + 1
	else:
		_halo.texture = RAYS
	_halo.z_index = 1
	add_child(_halo)
	_ring = Sprite2D.new()
	_ring.texture = RING
	_ring.z_index = 1
	add_child(_ring)
	_glyph = Sprite2D.new()
	_glyph.z_index = 1
	add_child(_glyph)
	_trigger = SwitchTrigger.new(self, _paint, restore, changed.emit)
	_trigger.bind(_glyph)
	if hung:
		var mount := CHAIN_MOUNT.instantiate() as ChainMount
		mount.position = Vector2(0.0, -7.0)
		add_child(mount)


func _physics_process(_delta: float) -> void:
	if _trigger.is_player_dead():
		return
	_trigger.refresh_look()
	if _cool > 0:
		_cool -= 1
	if _struck > 0:
		_struck -= 1
		_paint_struck()
	if _left > 0:
		_left -= 1
		if _left == 0:
			_trigger.set_on(false)
		else:
			_paint_halo()
	_trigger.refresh_cables(cable)


func hit(source: StringName) -> bool:
	match source:
		&"projectile":
			if not by_projectile:
				return false
		&"dash":
			if not by_dash:
				return false
		&"blast":
			if not by_blast:
				return false
		&"hook":
			if not by_hook:
				return false
		&"stalactite":
			if not by_stalactite:
				return false
		_:
			return false
	_struck = STRUCK_TICKS
	_paint_struck()
	match mode:
		Mode.LATCH:
			if not _trigger.on:
				_trigger.set_on(true)
		Mode.TIMED:
			_left = _total
			if not _trigger.on:
				_trigger.set_on(true)
			_paint_halo()
		_:
			if _cool > 0:
				return true
			_cool = DEBOUNCE_TICKS
			_trigger.set_on(not _trigger.on)
	return true


static func see_through_bodies(tree: SceneTree, world: World2D = null) -> Array[RID]:
	if _clear_version != SwitchLink.version:
		_clear_version = SwitchLink.version
		_clear_by_world.clear()
	if not _clear_by_world.has(world):
		var bodies: Array[RID] = []
		for target in tree.get_nodes_in_group("switch_targets"):
			if target.see_through and (world == null or target.get_world_2d() == world):
				bodies.append(target.get_rid())
		_clear_by_world[world] = bodies
	var cached: Array[RID] = _clear_by_world[world]
	return cached


func is_on() -> bool:
	return _trigger.on if _trigger != null else false


func is_urgent() -> bool:
	return mode == Mode.TIMED and is_on() and _left <= Engine.physics_ticks_per_second


func ring_texture() -> Texture2D:
	return _ring.texture


func is_halo_visible() -> bool:
	return _halo.visible


func cable_start() -> Vector2:
	return global_position


func snapshot_on() -> bool:
	return _trigger.snap if _trigger != null else false


func take_snapshot() -> void:
	_trigger.take_snapshot(mode != Mode.TIMED)


func restore() -> void:
	_left = 0
	_cool = 0
	_struck = 0
	_paint_struck()
	if _trigger.on != _trigger.snap:
		_trigger.set_on(_trigger.snap)
	else:
		_paint()


func _paint() -> void:
	_trigger.paint_glyph()
	_paint_halo()


func _paint_halo() -> void:
	_halo.modulate = SwitchLink.accent(self, symbol, channel)
	if mode == Mode.TIMED:
		_halo.frame = ceili(float(_left) / _total * TIMER_STEPS) if _trigger.on else 0
		_trigger.cables.paint(_trigger.on, float(_left) / _total if _left > 0 else 1.0)
	else:
		_halo.visible = _trigger.on


func _paint_struck() -> void:
	_ring.texture = STRUCK if _struck > 0 else RING
	var jolt := Vector2(1, 0) if _struck > STRUCK_TICKS / 2.0 else Vector2.ZERO
	_ring.position = jolt
	_glyph.position = jolt
	_glyph.self_modulate = Color.BLACK if _struck > 0 else Color.WHITE
