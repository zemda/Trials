class_name Landfall
extends Node
## the ground shakes under him each time he comes down hard from the door of the act

@export var from_speed := 640.0
@export var strength := 9.0
@export var time := 0.4
## px from the door within which he lands
@export var within := 480.0

@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	_player.landed.connect(_on_landed)


func _on_landed(speed: float) -> void:
	var door := LevelManager.of(self).player_start_point.global_position
	if speed >= from_speed and _player.global_position.distance_to(door) <= within:
		_player.camera.shake(strength, time)
