class_name PhaseController
extends Node

enum Mode { JUMP, BEAT, MANUAL }

const PENDING_META := &"phase_controller_pending"
const BLINK_TICKS := 6
const BURST_RANGE := 520.0

signal swapped(group: int)

## JUMP swaps on every player jump, BEAT on a fixed beat, MANUAL only through swap() and set_state().
@export var mode: Mode = Mode.JUMP
## Length of one beat in physics ticks (BEAT mode).
@export_range(10, 3600) var beat_ticks: int = 120
## Ticks before each beat swap during which the blocks blink.
@export_range(0, 600) var warn_ticks: int = 30
## The group that is solid at level start and after a respawn without a checkpoint.
@export_range(0, 1) var start_group: int = 0
## Switches the automatic triggers on or off; swap() and set_state() still work.
@export var active: bool = true

var group := 0
var beat_phase := 0

var _blocks: Array[PhaseBlock] = []
var _player: Player
var _checkpoint_group := 0
var _restore_pending := false
var _last_jump_frame := -1


static func attach(block: PhaseBlock) -> void:
	var tree := block.get_tree()
	for node in tree.get_nodes_in_group("phase_controller"):
		if not node.is_queued_for_deletion():
			(node as PhaseController).register(block)
			return
	if tree.has_meta(PENDING_META) or block.get_parent() == null:
		return
	tree.set_meta(PENDING_META, true)
	_create_for.call_deferred(tree, weakref(block.get_parent()))


static func _create_for(tree: SceneTree, parent_ref: WeakRef) -> void:
	tree.remove_meta(PENDING_META)
	var parent := parent_ref.get_ref() as Node
	if parent == null or not parent.is_inside_tree():
		return
	var created := PhaseController.new()
	created.name = "PhaseController"
	parent.add_child(created)


func _init() -> void:
	process_physics_priority = 900
	add_to_group("phase_controller")


func _ready() -> void:
	group = start_group
	_checkpoint_group = start_group
	for node in get_tree().get_nodes_in_group("phase_blocks"):
		register(node)
	_bind_player()
	_bind_checkpoints.call_deferred()


func _exit_tree() -> void:
	_unbind_player()


func register(block: PhaseBlock) -> void:
	if block in _blocks:
		return
	_blocks.append(block)
	block.tree_exiting.connect(_forget.bind(block), CONNECT_ONE_SHOT)
	block.apply(group, true)


func swap() -> void:
	set_state(1 - group)


func set_state(new_group: int) -> void:
	group = new_group
	_apply(false)
	beat_phase = 0
	swapped.emit(group)


func set_active(on: bool) -> void:
	active = on
	if not on:
		_set_warn(false)


func ticks_to_swap() -> int:
	return beat_ticks - beat_phase


func _physics_process(_delta: float) -> void:
	if _player == null:
		_bind_player()
		return
	if _player.is_dead:
		return
	if _restore_pending:
		_restore_pending = false
		group = _checkpoint_group
		beat_phase = 0
		_set_warn(false)
		_apply(true)
		return
	if mode != Mode.BEAT or not active:
		return
	beat_phase += 1
	var left := beat_ticks - beat_phase
	if left <= 0:
		set_state(1 - group)
		_set_warn(false)
	elif left <= warn_ticks:
		_set_warn(floori(float(warn_ticks - left) / BLINK_TICKS) % 2 == 0)


func _apply(instant: bool) -> void:
	var near := _player != null and not instant
	for block in _blocks:
		block.apply(group, instant)
		if near and block.global_position.distance_squared_to(_player.global_position) < BURST_RANGE * BURST_RANGE:
			block.burst()


func _set_warn(on: bool) -> void:
	for block in _blocks:
		block.set_warn(on)


func _forget(block: PhaseBlock) -> void:
	_blocks.erase(block)


func _bind_player() -> void:
	var found := get_tree().get_first_node_in_group("Player") as Player
	if found == null or found == _player:
		return
	_unbind_player()
	_player = found
	_player.jumped.connect(_on_jumped)
	_player.player_death.connect(_on_death)


func _unbind_player() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.jumped.is_connected(_on_jumped):
		_player.jumped.disconnect(_on_jumped)
	if _player.player_death.is_connected(_on_death):
		_player.player_death.disconnect(_on_death)
	_player = null


func _bind_checkpoints() -> void:
	for node in get_tree().get_nodes_in_group("checkpoints"):
		if node.has_signal("checkpoint_activated") and not node.checkpoint_activated.is_connected(_on_checkpoint):
			node.checkpoint_activated.connect(_on_checkpoint)


func _on_jumped() -> void:
	if mode != Mode.JUMP or not active or _player.is_dead or not _player.is_physics_processing():
		return
	var frame := Engine.get_physics_frames()
	if frame == _last_jump_frame:
		return
	_last_jump_frame = frame
	set_state(1 - group)


func _on_death() -> void:
	_restore_pending = true


func _on_checkpoint(_checkpoint: Node) -> void:
	_checkpoint_group = group
