class_name KeepsPace
extends Node

@export var house: WalkingHouse
## x of him from, to
@export var between := Vector2.ZERO
## px it stays behind him
@export var behind := 96.0


func _init() -> void:
	# ahead of the houses
	process_physics_priority = -11


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var x := player.global_position.x
	if x > between.x and x < between.y and x - behind > house.at.x:
		house.heel(x - behind)
