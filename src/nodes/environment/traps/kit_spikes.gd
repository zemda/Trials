extends Node2D

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	var kit := MapKit.of(self)
	if kit != null:
		KitPlate.attach(self, kit, [_sprite])
