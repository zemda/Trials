extends TrapState

## tiles it comes out of its box while it shows itself
const PEEK := 2.5
const PEEKS := 2

@onready var shuttle: Shuttle = owner

var _lit := false
var _shows := 0


func _enter() -> void:
	_lit = false
	_shows = maxi(shuttle.wait - roundi(shuttle.warn * Engine.physics_ticks_per_second), 0)
	if _shows > 0:
		var blade := shuttle.get_node("Blade") as Node2D
		blade.position = shuttle.middle(0.0)
		blade.scale.x = -1.0 if (shuttle.reach < 0.0) != shuttle.from_far else 1.0
		blade.reset_physics_interpolation()
		blade.show()


func update(_delta: float) -> void:
	shuttle.wait -= 1
	if _shows > 0:
		_peek()
	if not _lit and shuttle.is_lit():
		_lit = true
		shuttle.queue_redraw()
		shuttle.warned.emit(shuttle.from_far)


func _peek() -> void:
	var left := maxi(shuttle.wait - roundi(shuttle.warn * Engine.physics_ticks_per_second), 0)
	var share := 1.0 - left / float(_shows)
	shuttle.peek = absf(sin(PI * PEEKS * share)) * PEEK * Shuttle.TILE
	# one knock as each peek begins
	if left > 0 and (_shows - 1 - left) % ceili(_shows / float(PEEKS)) == 0:
		(shuttle.get_node("Blade/Knock") as AudioStreamPlayer2D).play()


func _exit() -> void:
	shuttle.peek = 0.0


func _transition() -> int:
	return states.FLYING if shuttle.wait <= 0 else states.NONE
