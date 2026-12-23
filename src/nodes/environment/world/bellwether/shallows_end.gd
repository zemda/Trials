class_name ShallowsEnd
extends Node
## the ground stops behind him, house after house goes under as the edge passes it

@export var houses: Array[WalkingHouse] = []
## or they give notice first, as long as they hold
@export var warned: Array[Stumble] = []
## it comes once he stands on this one
@export var starts_on: WalkingHouse
## px behind him at most
@export var behind := 256.0
## px a second
@export var speed := 192.0

var _edge := -INF


func _init() -> void:
	# ahead of the houses
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func reset() -> void:
	_edge = -INF


func _physics_process(delta: float) -> void:
	if _edge == -INF:
		if WalkingHouse.mount() == starts_on:
			_edge = GameManager.get_player().global_position.x - behind
		return
	_edge = maxf(_edge + speed * delta, GameManager.get_player().global_position.x - behind)
	for house in houses:
		if house.at.x < _edge:
			house.go_under()
	for stumble in warned:
		if stumble.house.at.x < _edge + speed * stumble.holds:
			stumble.start()
