class_name DryHook
extends SoundCue
## The click of a hook that finds nothing, for a place where there is hardly anything to hang on to.

@export_range(0.0, 1.0, 0.05) var force := 0.35

var _player: Player


func _ready() -> void:
	_player = GameManager.get_player()
	_player.hook.missed.connect(_on_missed)


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"attach_rope") and not _player.is_attached_to_rope and not _player.wants_to_grab_rope():
		_click()


# what it strikes answers by itself
func _on_missed(_at: Vector2, normal: Vector2) -> void:
	if normal == Vector2.ZERO:
		_click()


func _click() -> void:
	say_at(_player.global_position, &"miss", force)
