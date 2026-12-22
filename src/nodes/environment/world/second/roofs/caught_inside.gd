class_name CaughtInside
extends Caught
## goes on as soon as he has come into a part of the act

@export var inside := Rect2()
## stays in the middle of the view from then on
@export var before_him: Node2D
## seconds after which he goes through it, never when it is 0
@export var breaks_at := 0.0
@export var crash: AudioStreamPlayer2D
@export var shake := 7.0
## leads on as soon as it has lasted that long, however far he has fallen
@export var door: Threshold
@export var lasts := 0.0

var _broken := false


func _process(delta: float) -> void:
	var is_in := inside.has_point(_player.global_position)
	begins_at = inside.position.x if is_in else INF
	if is_in and before_him != null:
		before_him.global_position = _player.camera.get_screen_center_position()
	super(delta)
	var since := _time.seconds - _began
	if breaks_at > 0.0 and _broken != (since >= breaks_at):
		_broken = not _broken
		if _broken:
			crash.play()
			_player.camera.shake(shake, 0.4)
	if door != null and since >= lasts and not _player.is_dead and not LoadingScreen.is_shown():
		door.take()
		door = null
