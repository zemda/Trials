class_name CurtainCall
extends Node2D
## The last chalk. He stands on it, one knock, and all his tries at the scene that cost him most hang there at once.
## Then one from every act that felled him comes back to bow.

signal knocked
signal began
## the way out may open
signal over

@export var knock := 1.1

@onready var mark: ChalkMark = $Mark
@onready var crowd: TryCrowd = $Crowd
@onready var guests: TryGuests = $Guests
@onready var _fsm: FSM = $FSM

## it was seen or skipped
var is_over := false
var tries: Array[RecordedPlayer] = []
var job: BackgroundJob


func _ready() -> void:
	AgainInput.register()
	add_to_group(LevelManager.RESETS)
	crowd.process_mode = Node.PROCESS_MODE_DISABLED
	_fsm.set_host(self)


func _physics_process(delta: float) -> void:
	_fsm.step(delta)


func reset() -> void:
	is_over = false
	tries = []
	_fsm.change_state_to_default()
