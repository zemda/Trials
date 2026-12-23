class_name PhaseController
extends PhaseBinding

enum Mode { JUMP, BEAT, MANUAL }

const BLINK_TICKS := 6
const BURST_RANGE := 520.0

signal swapped(group: int)

## JUMP swaps on every player jump, BEAT on a fixed beat, MANUAL only through swap() and set_state()
@export var mode: Mode = Mode.JUMP
## Length of one beat in physics ticks (BEAT mode)
@export_range(10, 3600) var beat_ticks: int = 120
## Ticks before each beat swap during which the blocks blink
@export_range(0, 600) var warn_ticks: int = 30
## The group that is solid at level start and after a respawn without a checkpoint
@export_range(0, 1) var start_group: int = 0
## Switches the automatic triggers on or off, swap() and set_state() still work
@export var active: bool = true

var group := 0
var beat_phase := 0

var _blocks: Array[PhaseBlock] = []
var _player: Player
@export_storage var _checkpoint_group := 0
var _restore_pending := false
var _last_jump_frame := -1


func _init() -> void:
	super()
	process_physics_priority = 900
	add_to_group("phase_controller")
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(LevelManager.KEEPS)


func _ready() -> void:
	group = start_group
	_checkpoint_group = start_group
	register_existing()
	_bind_player()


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
	var found := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if found == null or found == _player:
		return
	_unbind_player()
	_player = found
	_player.jumped.connect(_on_jumped)


func _unbind_player() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.jumped.is_connected(_on_jumped):
		_player.jumped.disconnect(_on_jumped)
	_player = null


func _on_jumped() -> void:
	if mode != Mode.JUMP or not active or _player.is_dead or not _player.is_physics_processing():
		return
	var frame := Engine.get_physics_frames()
	if frame == _last_jump_frame:
		return
	_last_jump_frame = frame
	set_state(1 - group)


func reset() -> void:
	_restore_pending = true


func keep() -> void:
	_checkpoint_group = group
