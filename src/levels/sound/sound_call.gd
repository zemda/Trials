class_name SoundCall
extends SoundCue
## calls by itself every now and then

@export var key: StringName
## seconds from one to the next, at least and at most
@export var wait := Vector2(6.0, 18.0)

var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	_wait()


func _wait() -> void:
	get_tree().create_timer(_dice.randf_range(wait.x, wait.y), false, true).timeout.connect(_call)


func _call() -> void:
	say(key)
	_wait()
