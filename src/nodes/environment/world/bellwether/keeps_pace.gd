class_name KeepsPace
extends Node

@export var house: WalkingHouse
## x of him from, to
@export var between := Vector2.ZERO
## px it stays behind him
@export var behind := 96.0
## px behind him where it comes in, 0 it stands there already
@export var comes_in := 0.0
## come in with it
@export var others: Array[WalkingHouse] = []

var _came := false


func _init() -> void:
	# ahead of the houses
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)


func reset() -> void:
	_came = false


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var x := player.global_position.x
	if x <= between.x or x >= between.y:
		return
	if comes_in > 0.0 and not _came:
		_came = true
		var by := x - comes_in - house.at.x
		for one: WalkingHouse in [house] + others:
			one.put(one.at.x + by)
	if x - behind > house.at.x:
		house.heel(x - behind)
