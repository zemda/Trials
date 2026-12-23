class_name TakeStage
extends Node2D
## A scene that is played again. When a take is over the curtain falls, he starts anew and a puppet plays what he just did.

signal knocked(count: int)
## a new take begins, with the puppet or without
signal began
## he has got where the scene wanted him
signal played
## the take has gone wrong, nobody plays it
signal broke_off

## seconds of a take the puppet can play
@export var longest_take := 12.0
## seconds, what he stands around longer is left out
@export var longest_rest := 0.5
@export var knocks := 3
@export var knock_every := 0.18
## seconds the stage stays hidden, the scene is put back meanwhile
@export var closed_for := 0.15
## px the puppet is ahead of him when it comes down
@export var head_start := 44.0
## what the scene is about, he has made it when he stands on it
@export var goal := Rect2(16.0, -164.0, 80.0, 24.0)
## the stage turns round behind the curtain, what he did comes at him from the other side
@export var turns := false
## x of its middle
@export var middle := 0.0
## where a take begins, none is where the level does
@export var start: Node2D
## where he is set back while a puppet plays, out of its way, none is where a take begins
@export var refuge: Node2D
## a press of X is enough to clear it, there is no other take he could play again
@export var clears_on_tap := false

@onready var curtain: StageCut = $Curtain
@onready var cast: TakeCast = $Cast
@onready var _fsm: FSM = $FSM

var player: Player
var take: Take
## one take for each, in this order, played by the puppets in theirs
var marks: Array[ChalkMark] = []
## the one that asks or has been asked
var mark: ChalkMark
var is_played := false
## the next time the curtain falls the puppet forgets what it knows
var is_cleared := false

@export_storage var kept_parts: Array[PackedByteArray] = []

var _shown_parts: Array[PackedByteArray] = []
var _begins_at := Vector2.ZERO


func _enter_tree() -> void:
	player = GameManager.get_player()


func _ready() -> void:
	AgainInput.register()
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	# after he has moved
	process_physics_priority = 10
	_begins_at = (start if start != null else LevelManager.of(self).player_start_point).global_position
	for child in get_children():
		if child is ChalkMark:
			marks.append(child)
		elif child is TakePuppet:
			child.middle = global_position.x + middle
			cast.puppets.append(child)
	mark = marks[0]
	curtain.close()
	_fsm.set_host(self)


func _physics_process(delta: float) -> void:
	var here := to_local(player.global_position)
	cast.is_needed = not is_played or here.x < goal.position.x
	if player.is_dead:
		return
	_fsm.step(delta)
	if not is_played and cast.knows_anyone() and is_at_goal():
		is_played = true
		played.emit()


func begin_take() -> void:
	var is_alone := marks.size() == 1 or not cast.knows_anyone()
	take = Take.new(player, _set_back_to(), head_start, longest_take, longest_rest if is_alone else INF)
	take.forgives = is_alone
	for each in marks:
		each.forget()
	mark = marks[mini(cast.known(), marks.size() - 1)]
	is_played = false
	began.emit()


func record() -> void:
	if not player.is_dead and not cast.is_caught:
		take.add(cast.tick)


func is_at_goal() -> bool:
	return player.is_on_floor() and goal.has_point(to_local(player.global_position))


## what he did in this take is void, he tries again from his place. False when it was over already
func break_off() -> bool:
	if not _fsm.current_state.state_name in [&"OPENS", &"TAKE"]:
		return false
	take.break_off()
	broke_off.emit()
	return true


func has_a_wish() -> bool:
	return cast.known() < marks.size()


## the mark under him whose take he may play again, null when there is none
func mark_below_him() -> ChalkMark:
	for i in mini(cast.known() + 1, marks.size()):
		if marks[i].holds(player):
			return marks[i]
	return null


## nobody sees it, the curtain is down
func set_back() -> void:
	var part := take.finish()
	if is_cleared:
		cast.forget()
	elif part != null:
		cast.learn(marks.find(mark), TurnedPart.of(part, global_position.x + middle) if turns else part)
	is_cleared = false
	_shown_parts = cast.pack()
	kept_parts = _shown_parts
	LevelManager.of(self).keep_now(self)
	GameManager.disable_player_input()
	GameManager.place_player_in_level(_set_back_to(), false)
	player.camera.cut()


func _set_back_to() -> Vector2:
	return refuge.global_position if refuge != null and cast.knows_anyone() else _begins_at


func reset() -> void:
	if kept_parts != _shown_parts:
		_shown_parts = kept_parts
		cast.unpack(kept_parts)
	_fsm.change_state(_fsm.get_node(^"state_take") as FSMState)
	curtain.open()
	cast.start_over()
