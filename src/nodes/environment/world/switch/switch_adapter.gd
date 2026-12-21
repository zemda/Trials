class_name SwitchAdapter
extends Node2D

enum Mode { ACTIVE, TIDE_RUN, TIDE_PAUSE }

## Channel name(s) that drive this adapter, comma separated
@export var channel: String = ""
@export_enum("ANY", "ALL") var logic: int = 0
@export var invert: bool = false
## Node that gets driven: anything with set_active(bool), or a Tide
@export var target: NodePath
@export var mode: Mode = Mode.ACTIVE
@export var symbol: int = -1

var _input: SwitchInput
var _node: Node
var _last: int = -1
@export_storage var _snap_wanted: bool = false
var _player: Player = null
var _glyph := Sprite2D.new()


func _init() -> void:
	process_physics_priority = 10
	add_to_group("switch_driven")


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(restore):
		_player.player_death.disconnect(restore)


func _ready() -> void:
	_input = SwitchInput.new(self)
	_input.channel = channel
	_input.all = logic == 1
	_input.invert = invert
	_glyph.texture = SwitchLink.glyph(self, symbol, channel)
	_glyph.centered = true
	add_child(_glyph)
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(restore)


func _physics_process(_delta: float) -> void:
	if _node == null or not is_instance_valid(_node):
		_node = get_node_or_null(target)
		_last = -1
		if _node == null:
			return
	if _last == -1:
		_snap_wanted = _input.snapshot()
	_apply(_input.wanted(), false)


func take_snapshot() -> void:
	if _input != null:
		_snap_wanted = _input.snapshot()


func restore() -> void:
	if _input != null and _node != null and is_instance_valid(_node):
		_apply(_snap_wanted, true)


func cable_anchor() -> Vector2:
	return global_position


func _apply(on: bool, force: bool) -> void:
	_glyph.modulate = SwitchLink.accent(self, symbol, channel) if on else Color.WHITE
	match mode:
		Mode.ACTIVE:
			if force or _last != int(on):
				_node.set_active(on)
		Mode.TIDE_RUN:
			if force or _last != int(on):
				if on:
					_node.start()
				else:
					_node.stop()
		Mode.TIDE_PAUSE:
			if on:
				_node.pause_for(2.0 / 60.0)
	_last = int(on)
