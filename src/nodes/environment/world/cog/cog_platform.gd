class_name CogPlatform
extends AnimatableBody2D

const ART: Texture2D = preload("res://assets/sprites/world/cog/cog_platform.svg")

@onready var _art: Sprite2D = $Art


func _ready() -> void:
	_art.texture = MapKit.texture_for(self, MapKit.COG_PLATFORM, ART)
