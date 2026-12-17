class_name SwitchTarget
extends StaticBody2D

signal changed(on: bool)

enum Mode { TOGGLE, LATCH, TIMED }

const FRAME: Texture2D = preload("res://assets/sprites/switch/target_frame.svg")
const PIP: Texture2D = preload("res://assets/sprites/switch/pip.svg")
const IDLE_GRAY := Color(0.55, 0.55, 0.55)
const DEBOUNCE_TICKS := 15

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
var _player: Player = null
var _frame: Sprite2D
var _glyph: Sprite2D
var _pips: Array[Sprite2D] = []
var _cables: SwitchCables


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
	_frame = Sprite2D.new()
	_frame.texture = FRAME
	_frame.position = Vector2.ZERO
	add_child(_frame)
	_glyph = Sprite2D.new()
	_glyph.texture = SwitchLink.glyph(symbol, channel)
	_glyph.position = Vector2(0, -1)
	add_child(_glyph)
	if mode == Mode.TIMED:
		var count := clampi(roundi(duration), 3, 5)
		for i in count:
			var pip := Sprite2D.new()
			pip.texture = PIP
			pip.position = Vector2((i - (count - 1) * 0.5) * 3.0, 5)
			_pips.append(pip)
			add_child(pip)
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(restore)
	_paint()


func _physics_process(_delta: float) -> void:
	if _cool > 0:
		_cool -= 1
	if _left > 0:
		_left -= 1
		if _left == 0:
			_set_on(false)
		else:
			_paint_pips()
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
	match mode:
		Mode.LATCH:
			if not _on:
				_set_on(true)
		Mode.TIMED:
			_left = _total
			if not _on:
				_set_on(true)
			_paint_pips()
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


func snapshot_on() -> bool:
	return _snap


func take_snapshot() -> void:
	_snap = _on and mode != Mode.TIMED


func restore() -> void:
	_left = 0
	_cool = 0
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
	var colour := SwitchLink.accent(symbol, channel)
	_frame.modulate = colour if _on else IDLE_GRAY
	_glyph.modulate = colour if _on else colour.darkened(0.6)
	_paint_pips()


func _paint_pips() -> void:
	if _pips.is_empty():
		return
	var colour := SwitchLink.accent(symbol, channel)
	var lit := ceili(float(_left) / _total * _pips.size()) if _on else 0
	for i in _pips.size():
		_pips[i].modulate = colour if i < lit else Color(1, 1, 1, 0.25)
