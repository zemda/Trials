extends Node2D

@export var kit_key: StringName = MapKit.SPIKES

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	var kit := MapKit.of(self)
	if kit == null or not kit.has(kit_key):
		return
	_sprite.texture = kit.textures[kit_key]
	KitPlate.attach(self, kit, [_sprite])
