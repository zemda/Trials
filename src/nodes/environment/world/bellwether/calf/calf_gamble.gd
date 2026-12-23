class_name CalfGamble
extends Gamble
## the calf's back is the seat, and it runs with him instead of a throw

# his middle above its back
const SITS := 16.0

@export var calf: WalkingHouse


func _ready() -> void:
	super()
	process_physics_priority = -12


func _physics_process(delta: float) -> void:
	var half := calf.build.half()
	_entry = Rect2(calf.global_position.x - half, calf.deck_height() - mouth.y * TILE, half * 2.0, mouth.y * TILE + 4.0)
	if _show != null:
		calf.lead(calf.at.x, delta)
	else:
		_ahead.start_at(calf.global_position.x)
		_behind.start_at(calf.global_position.x)
	super(delta)


func _seat() -> Vector2:
	return Vector2(calf.global_position.x, calf.deck_height() - SITS)


func _middle() -> Vector2:
	return _seat()


# the calf goes under him, the last part is its toss onto the floor
func _fly_to(to: Vector2) -> void:
	var way := _ahead if _is_lucky else _behind
	var part := inverse_lerp(way.at(0.0).x, way.at(1.0).x, to.x)
	calf.lead(to.x, 1.0 / Engine.physics_ticks_per_second)
	var toss := clampf((part - 0.85) / 0.15, 0.0, 1.0)
	super(Vector2(to.x, lerpf(_seat().y, way.at(1.0).y, toss) - sin(PI * toss) * TILE))
