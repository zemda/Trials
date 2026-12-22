extends Area2D

@export var house: WalkingHouse
@export var to := 0.0
@export var pace := 40.0


func _ready() -> void:
	body_entered.connect(_walk_off)


func _walk_off(_body: Node2D) -> void:
	house.trot = pace
	house.heel(to)
