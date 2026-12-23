class_name CalfHerding
extends Node
## what the calf does when nobody drives it: at heels, sitting, or swimming where it is

@export var calf: WalkingHouse
## the house it walks behind, him when none
@export var leader: WalkingHouse
## px between it and what it follows
@export var gap := 24.0
## px in front of him that it keeps to
@export var ahead := 0.0
## seconds he stands before it sits
@export var sits_after := 3.0

# seconds he has been standing
var still := 0.0

@onready var _machine: FSM = $FSM


func _init() -> void:
	# ahead of the houses
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_machine.host = self
	reset()


func reset() -> void:
	still = 0.0
	if calf.swims:
		_machine.change_state_to(_machine.states.SWIM)
	else:
		_machine.change_state_to_default()


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	still = still + delta if player.is_on_floor() and absf(player.velocity.x) < 1.0 else 0.0
	_machine.step(delta)
