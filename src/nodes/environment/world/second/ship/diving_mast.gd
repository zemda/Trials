class_name DivingMast
extends WreckPiece
## a mast that has flown far enough and goes down

## seconds of air before it goes down
@export var dives_after := 1.95
## px per second squared
@export var fall := 600.0
## radians it leans over in a second of that
@export var lean := 0.7


func position_at(ticks: int) -> Vector2:
	return super(ticks) + Vector2.DOWN * fall / 2.0 * _dived(ticks) ** 2


func angle_at(ticks: int) -> float:
	return lean * _dived(ticks)


func _dived(ticks: int) -> float:
	return maxf(RoomClock.seconds(ticks) - dives_after, 0.0)
