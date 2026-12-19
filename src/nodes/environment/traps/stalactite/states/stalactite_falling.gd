extends StalactiteState

var _fall_speed: float = 0.0
var _drift_speed: float = 0.0
var _landed: bool = false


func is_lethal() -> bool:
	return true


func _enter() -> void:
	_fall_speed = 0.0
	_drift_speed = 0.0
	_landed = false
	rock.fall_ticks = 0


func update(_delta: float) -> void:
	rock.fall_ticks += 1
	var dt := 1.0 / Engine.physics_ticks_per_second
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity") * rock.gravity_scale
	var pull := rock.wind_pull()
	_drift_speed += pull.x * dt
	_fall_speed = clampf(_fall_speed + (gravity + pull.y) * dt, 0.0, rock.max_fall_speed)
	_landed = rock.move_body(Vector2(_drift_speed * dt, _fall_speed * dt))


func _transition() -> int:
	if _landed:
		return states.BROKEN
	return states.NONE
