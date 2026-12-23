class_name CurtainUp
extends Node
## A stage he walks into has its curtain up, he sees the room before he plays it.

@export var stage: TakeStage


func _ready() -> void:
	_open.call_deferred()


func _open() -> void:
	stage.curtain.open()
