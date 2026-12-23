class_name CurtainUp
extends Node

@export var stage: TakeStage


func _ready() -> void:
	_open.call_deferred()


func _open() -> void:
	stage.curtain.open()
