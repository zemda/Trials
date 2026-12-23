class_name ThrownCat
extends AnimationPlayer


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	Heartbeat.of(self).beat.connect(_on_beat)


func reset() -> void:
	play(&"waits")


func _on_beat() -> void:
	play(&"flies")
	queue(&"sits")
