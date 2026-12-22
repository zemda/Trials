class_name CaughtUp
extends Node

@export var chapel: Chapel
@export var house: WalkingHouse
## seconds until the next one comes when he has none
@export var after := 3.0

var _call := BellWave.Call.new()
var _alone := 0.0


func _init() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_call.reach = INF
	for hand in chapel.hands:
		hand.fell.connect(_on_hand_fell)


# where he needs it it stands there already
func reset() -> void:
	_alone = 0.0
	if chapel.count() == Chapel.FAR_PAIR:
		house.at.y = 0.0
		house.gait.plant(house.at)
		_send(0.0)


func _physics_process(delta: float) -> void:
	if house.is_gone():
		house.reset()
	if chapel.count() != Chapel.FAR_PAIR or house.is_here():
		_alone = 0.0
	_alone += delta
	if _alone >= after:
		_alone = 0.0
		_send(0.0)
	elif chapel.count() == Chapel.GONE and house.at.y < house.row:
		_send(house.row)


func _send(row: float) -> void:
	_call.row = row
	house.ring_passes(Vector2(house.at.x, 0.0), 0.0, INF, _call)


func _on_hand_fell() -> void:
	if house.at.y < HouseRows.HALF:
		house.go_under()
