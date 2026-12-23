class_name TakeCast
extends Node
## Everybody who plays what he did, in one round. Each begins in the tick he left his place.

## all are away, what they moved goes back
signal round_began

var puppets: Array[TakePuppet] = []
## they come again and again until he has got past the scene
var is_needed := true
## the take is over but the light still on, nobody goes from under him
var is_ending := false
## of the round, below 0 the first is still let down
var tick := 0
## he landed on one of them in the air, all wait
var is_caught := false

## something else has the stage, the next round waits for it
var _is_kept_off := false

@onready var _player := GameManager.get_player()


func _enter_tree() -> void:
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	# ahead of him, so he is carried in the same tick
	process_physics_priority = -10


func _physics_process(delta: float) -> void:
	if _is_kept_off or not knows_anyone():
		return
	if _is_over():
		if not is_needed:
			return
		_begin_round()
	is_caught = false
	for puppet in puppets:
		is_caught = puppet.catches(_player, delta) or is_caught
	if not is_caught:
		tick += 1
	for puppet in puppets:
		puppet.is_stood_on = is_ending or _is_stood_on(puppet)
		puppet.play(tick, delta)
		if puppet.strikes(_player):
			_player.die()


func knows_anyone() -> bool:
	return not puppets.is_empty() and puppets[0].knows_a_take()


func known() -> int:
	return puppets.filter(func(puppet: TakePuppet) -> bool: return puppet.knows_a_take()).size()


## the ones after it have learned their parts beside another one, they forget them
func learn(which: int, part: RecordingPart) -> void:
	for i in range(which, puppets.size()):
		puppets[i].learn(part if i == which else null)
	_begin_at_nought()
	start_over()


func forget() -> void:
	learn(0, null)


## one of them plays in it
func wears(costume: Costume) -> bool:
	return puppets.any(func(puppet: TakePuppet) -> bool: return puppet.wears(costume))


func start_over() -> void:
	_send_away()
	if knows_anyone():
		_begin_round()


## the round is over at once and the next one waits until the stage is free
func keep_off() -> void:
	_send_away()
	_is_kept_off = true


func let_on() -> void:
	_is_kept_off = false


func pack() -> Array[PackedByteArray]:
	var packed: Array[PackedByteArray] = []
	for puppet in puppets:
		if puppet.knows_a_take():
			packed.append(puppet.part.pack())
	return packed


func unpack(packed: Array[PackedByteArray]) -> void:
	for i in puppets.size():
		puppets[i].learn(RecordingPart.unpack(packed[i]) if i < packed.size() else null)
	start_over()


func _send_away() -> void:
	for puppet in puppets:
		puppet.start_over()
	is_caught = false
	_is_kept_off = false


func _begin_at_nought() -> void:
	var first := INF
	for puppet in puppets:
		if puppet.knows_a_take():
			first = minf(first, puppet.part.start)
	for puppet in puppets:
		if puppet.knows_a_take():
			puppet.part.start -= first


func _begin_round() -> void:
	tick = 0
	for puppet in puppets:
		if puppet.knows_a_take():
			tick = mini(tick, puppet.sets_out_at())
	round_began.emit()


func _is_over() -> bool:
	return puppets.all(func(puppet: TakePuppet) -> bool: return puppet.has_played())


func _is_stood_on(puppet: TakePuppet) -> bool:
	for other in puppets:
		if other != puppet and other.is_on_its_feet() and puppet.is_under(other.global_position):
			return true
	return false
