class_name SwitchTarget
extends StaticBody2D

signal changed(on: bool)

enum Mode { TOGGLE, LATCH, TIMED }

const RING: Texture2D = preload("res://assets/sprites/switch/target_ring.svg")
const STRUCK: Texture2D = preload("res://assets/sprites/switch/target_struck.svg")
const RAYS: Texture2D = preload("res://assets/sprites/switch/target_rays.svg")
const TIMER: Texture2D = preload("res://assets/sprites/switch/target_timer.svg")
const TIMER_STEPS := 12
const DEBOUNCE_TICKS := 15
const STRUCK_TICKS := 8
const URGENT_TICKS := 60

## Channel name(s) this target drives, comma separated.
@export var channel: String = ""
@export_enum("TOGGLE", "LATCH", "TIMED") var mode: int = 0
## Seconds a timed target stays on.
@export var duration: float = 4.0
@export var by_projectile: bool = true
@export var by_dash: bool = true
@export var by_blast: bool = true
@export var by_hook: bool = true
@export var by_stalactite: bool = true
## Enemies see and aim through it, so their shots and dashes can be lured into it; off, they treat it as a wall.
@export var see_through: bool = true
## Colour and glyph index, -1 derives them from the channel.
@export var symbol: int = -1
## Draw the cable to the things it drives.
@export var cable: bool = true

static var _clear: Array[RID] = []
static var _clear_version := -1

var _on: bool = false
var _snap: bool = false
var _left: int = 0
var _total: int = 1
var _cool: int = 0
var _struck: int = 0
var _player: Player = null
var _ring: Sprite2D
var _glyph: Sprite2D
var _halo: Sprite2D
var _cables: SwitchCables
var _look: int = -1


func _init() -> void:
	process_physics_priority = -10
	collision_layer = 1
	collision_mask = 0
	add_to_group("switch_targets")
	add_to_group("switch_triggers")


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(restore):
		_player.player_death.disconnect(restore)


func _ready() -> void:
	_cables = SwitchCables.new(self)
	_total = maxi(1, roundi(duration * 60.0))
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
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(restore)
	_paint()


func _physics_process(_delta: float) -> void:
	if _look != SwitchLink.version:
		_paint()
	if _cool > 0:
		_cool -= 1
	if _struck > 0:
		_struck -= 1
		_paint_struck()
	if _left > 0:
		_left -= 1
		if _left == 0:
			_set_on(false)
		else:
			_paint_halo()
	_cables.refresh(_on, cable)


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
			if not _on:
				_set_on(true)
		Mode.TIMED:
			_left = _total
			if not _on:
				_set_on(true)
			_paint_halo()
		_:
			if _cool > 0:
				return true
			_cool = DEBOUNCE_TICKS
			_set_on(not _on)
	return true


## Bodies of the targets that enemy sight and shot planning look through.
static func see_through_bodies(tree: SceneTree) -> Array[RID]:
	if _clear_version != SwitchLink.version:
		_clear_version = SwitchLink.version
		_clear.clear()
		for target in tree.get_nodes_in_group("switch_targets"):
			if target.see_through:
				_clear.append(target.get_rid())
	return _clear


func is_on() -> bool:
	return _on


## True in the last second of a timed target, so what it drives can warn.
func is_urgent() -> bool:
	return mode == Mode.TIMED and _on and _left <= URGENT_TICKS


func cable_start() -> Vector2:
	return global_position


func snapshot_on() -> bool:
	return _snap


func take_snapshot() -> void:
	_snap = _on and mode != Mode.TIMED


func restore() -> void:
	_left = 0
	_cool = 0
	_struck = 0
	_paint_struck()
	if _on != _snap:
		_set_on(_snap)
	else:
		_paint()


func _set_on(value: bool) -> void:
	_on = value
	_paint()
	_cables.paint(_on)
	changed.emit(_on)


func _paint() -> void:
	_look = SwitchLink.version
	_glyph.texture = SwitchLink.glyph(self, symbol, channel)
	_glyph.modulate = SwitchLink.accent(self, symbol, channel) if _on else Color.WHITE
	_paint_halo()


func _paint_halo() -> void:
	_halo.modulate = SwitchLink.accent(self, symbol, channel)
	if mode == Mode.TIMED:
		_halo.frame = ceili(float(_left) / _total * TIMER_STEPS) if _on else 0
		_cables.paint(_on, float(_left) / _total if _left > 0 else 1.0)
	else:
		_halo.visible = _on


func _paint_struck() -> void:
	_ring.texture = STRUCK if _struck > 0 else RING
	var jolt := Vector2(1, 0) if _struck > STRUCK_TICKS / 2.0 else Vector2.ZERO
	_ring.position = jolt
	_glyph.position = jolt
	_glyph.self_modulate = Color.BLACK if _struck > 0 else Color.WHITE
