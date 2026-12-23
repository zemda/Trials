class_name HerdFleet
extends HerdRow

const DEEP := 270.0
const SHORE := 460.0
const BREAKS := Vector2(66.0, 14.0)


func bow(i: int) -> Vector4:
	var at := houses[i].pose.at
	var half := houses[i].painter.build.half()
	return Vector4(at.x + _turn(at.x, length) - gone + half, at.y, half * 2.0, smoothstep(BREAKS.x, BREAKS.y, _ground(at.x)))


func _turn(x: float, _period: float) -> float:
	return -floorf((x - first) / length) * length


func _ground(x: float) -> float:
	var on := x + _turn(x, length) - first
	return DEEP * (1.0 - smoothstep(0.0, SHORE, minf(on, length - on)))


func _walk(house: HerdHouse, delta: float) -> void:
	super(house, delta)
	if house.is_seen:
		house.lies(_ground(house.pose.at.x))
