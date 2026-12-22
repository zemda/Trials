extends Node
## holds a house down, stands in for a sleeping one

@export var house: WalkingHouse
@export var by := -96.0


func _ready() -> void:
	house.ducks = false


func _physics_process(_delta: float) -> void:
	house.lift = by
