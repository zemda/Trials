class_name Topple
extends WreckPiece
## something tall turns about its foot on its room's time, the level puts it where it will lie

## from the middle of that place to its foot, in tiles
@export var foot := Vector2(-7.0, 0.0)
## degrees between how it stands and how it lies
@export_range(0.0, 90.0) var leans := 80.0
## seconds of air until it lies
@export var falls_for := 1.0
## stays level all the way, like a bell in its frame
@export var plumb := false


func position_at(ticks: int) -> Vector2:
	return _home + (foot - foot.rotated(_swing(ticks))) * TILE


func angle_at(ticks: int) -> float:
	return 0.0 if plumb else _swing(ticks)


func last_tick() -> int:
	return ceili((delay + falls_for) * Engine.physics_ticks_per_second)


## slowly at first
func _swing(ticks: int) -> float:
	var fallen := clampf((RoomClock.seconds(ticks) - delay) / falls_for, 0.0, 1.0)
	return deg_to_rad(leans) * (1.0 - fallen * fallen) * signf(foot.x)
