class_name Support
extends Node2D

@export var length := 48.0:
	set(value):
		length = value
		if is_node_ready():
			_fit()

@onready var _body: Sprite2D = $Body
@onready var _foot: Sprite2D = $Foot


func _ready() -> void:
	_fit()


func _fit() -> void:
	_body.region_rect = Rect2(0.0, 0.0, _body.texture.get_width(), length)
	_foot.position.y = length
