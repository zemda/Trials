class_name RideEnds
extends Node
## the house he rides lies down for good: from then on he cannot die, the act is over when he gets off or after a while

signal over

# px under the ridge
const OFF := 12.0

@export var ride: WalkingHouse
## goes into the row of the ride from this x on and lies down with it
@export var calf: WalkingHouse
@export var joins := 0.0
## walk away meanwhile, one after the other goes dark
@export var others: Array[WalkingHouse] = []
@export var goes_dark := 1.1
@export var follows := 0.4
@export var stays := 3.0

# s since it lay down
var _since := -1.0


func _init() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	ride.knelt.connect(_on_knelt)


func reset() -> void:
	if _since >= 0.0:
		GameManager.get_player().untouchable = false
	_since = -1.0
	set_physics_process(true)


func _on_knelt() -> void:
	_since = 0.0
	GameManager.get_player().untouchable = true


func _physics_process(delta: float) -> void:
	if calf.at.x > joins and absf(calf.at.y - ride.at.y) > HouseRows.HALF:
		calf.cross()
	if _since < 0.0:
		return
	_since += delta
	if _since > follows and absf(calf.at.y - ride.at.y) < WalkingHouse.HERE:
		calf.kneel()
	for i in others.size():
		others[i].lit = 1.0 - clampf(_since / goes_dark - i, 0.0, 1.0)
	if _since >= stays or GameManager.get_player().body_rect().end.y > ride.deck_height() + OFF:
		set_physics_process(false)
		over.emit()
