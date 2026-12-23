class_name StrokeCue
extends SoundCue
## Every stroke of chalk is heard, wiping them off is not.

@export var strokes: Sprite2D
@export var key := &"chalk"


func _ready() -> void:
	strokes.frame_changed.connect(_on_frame_changed)


func _on_frame_changed() -> void:
	if strokes.frame > 0:
		say(key)
