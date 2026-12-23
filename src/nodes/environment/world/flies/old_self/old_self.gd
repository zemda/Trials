class_name OldSelf
extends Node2D
## What he did before a hand took him is done again by a wooden one. It pulls its string too, and the hand goes for it.

## there is another part, or none any more
signal learned

@export var watch: StringWatch
@export var hands: Array[BoneHand]
## heights between which he needs it, the upper first
@export var helps_between := Vector2(-INF, INF)
@export var longest_take := 12.0
@export var longest_rest := 0.5
@export var head_start := 44.0
@export var comes_in := 0.7
## s it is away before it plays again
@export var pauses := 0.9
## it only learns what he did there, none is anywhere
@export var mark: ChalkMark
## those who pull in the same moment as it does
@export var together_with: Array[OldSelf] = []
## what it plays once before he has done anything
@export var rehearsed: PackedByteArray

## what he did on the mark, it outlives a death and the end of a game
@export_storage var kept := PackedByteArray()

@onready var figure: PuppetFigure = $Figure
@onready var _fsm: FSM = $FSM

var part: RecordingPart
## where it stands
var place := Vector2.ZERO
## the hand that has it
var taker: BoneHand

var _take: Take
var _pulls_at := 0.0
var _player: Player
var _is_rehearsal := false
var _known := PackedByteArray()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	process_physics_priority = 10
	_player = GameManager.get_player()
	for hand in hands:
		hand.crushed.connect(_on_crushed)
		hand.struck.connect(_on_struck.bind(hand))
	for flag: Checkpoint in get_tree().get_nodes_in_group(Checkpoint.GROUP):
		flag.checkpoint_activated.connect(_begin_take.unbind(1))
	_fsm.set_host(self)
	if not rehearsed.is_empty():
		_learn(RecordingPart.unpack(rehearsed))
		_is_rehearsal = part != null
	# there may be no flag before it
	_begin_take.call_deferred()


func _physics_process(delta: float) -> void:
	if _take != null and not _player.is_dead:
		_take.add()
	_fsm.step(delta)


func reset() -> void:
	if kept != _known:
		_known = kept
		_learn(null if kept.is_empty() else RecordingPart.unpack(kept))
	_begin_take()
	_fsm.change_state_to_default()


func is_needed() -> bool:
	var height := _player.global_position.y
	return part != null and height > helps_between.x and height < helps_between.y


## those it pulls with are ready as well
func is_ready() -> bool:
	return part == null or _fsm.current_state.state_name in [&"AWAY", &"COMES"] and _fsm.current_state.is_ready()


func may_come() -> bool:
	return together_with.all(func(other: OldSelf) -> bool: return other.is_ready())


## s it hangs there until its pull falls together with theirs
func waits_for_them() -> float:
	var latest := _pulls_at
	for other in together_with:
		if other.part != null:
			latest = maxf(latest, other._pulls_at)
	return latest - _pulls_at


func pulls_string() -> void:
	watch.feel(place)


func _begin_take() -> void:
	_take = Take.new(_player, LevelManager.of(self).respawn_position(), head_start, longest_take, longest_rest)


func _on_crushed() -> void:
	if _take == null or mark != null and absf(_player.global_position.x - mark.global_position.x) > mark.half_width:
		return
	var played := _take.finish()
	_take = null
	if played == null:
		return
	_learn(played)
	if mark != null:
		_keep(played)


func _keep(played: RecordingPart) -> void:
	kept = played.pack()
	_known = kept
	LevelManager.of(self).keep_now(self)


func _learn(played: RecordingPart) -> void:
	part = played
	_pulls_at = 0.0 if played == null else _pull_in(played)
	_is_rehearsal = false
	learned.emit()


# s from its first sample
func _pull_in(played: RecordingPart) -> float:
	for row in played.samples:
		if played.player.figure_at(row) & RigStateCodec.BIT_ROPE != 0:
			return row / float(Engine.physics_ticks_per_second)
	return 0.0


func _on_struck(at: Vector2, hand: BoneHand) -> void:
	if _fsm.current_state.state_name != &"PLAYS" or absf(place.x - at.x) > hand.palm * BoneHand.TILE * 0.5:
		return
	taker = hand
	hand.hold()
	if _is_rehearsal:
		part = null
	_fsm.change_state_to(_fsm.states["TAKEN"])
