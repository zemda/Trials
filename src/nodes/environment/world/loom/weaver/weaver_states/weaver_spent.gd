extends WeaverState
## her own line has snapped, she hangs in his. That gives way fibre by fibre, and a strand of it goes whenever he lands on it.

@export var every := 1.1
## px/s he has to come down with
@export var lands := 90.0
## seconds he stands still on it until one goes by itself
@export var patience := 6.0

var _left := 0.0
var _stood := 0.0
var _fell := 0.0
var _was_down := false


func _enter() -> void:
	_left = every
	_stood = 0.0
	_fell = 0.0
	_was_down = true


func update(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = every
		weaver.shudder(55.0)
		weaver.fray.snap()
	_feel_him(GameManager.get_player(), delta)


func _exit() -> void:
	weaver.fray.take_off()


func _feel_him(player: Player, delta: float) -> void:
	var line := weaver.fray.line
	var is_down := player.is_on_floor()
	var hit := player.get_last_slide_collision() if is_down and not _was_down and _fell > lands else null
	# nobody lands on a steep one
	var waits := line.is_steep() or line.carries(player) and absf(player.velocity.x) < 5.0
	_stood = _stood + delta if waits else 0.0
	if hit != null and hit.get_collider() == line or _stood > patience:
		_stood = 0.0
		weaver.shudder(130.0)
		player.camera.shake(3.0, 0.2)
		weaver.fray.tear()
	_was_down = is_down
	_fell = player.velocity.y
