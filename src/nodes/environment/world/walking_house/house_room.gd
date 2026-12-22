class_name HouseRoom
extends RefCounted

const APART := 24.0
const CROSS_TIME := 1.9


static func is_free(house: WalkingHouse, herd: Array[WalkingHouse], row: float) -> bool:
	for other in herd:
		if other != house and not other.slips_past and absf(other.at.y - row) < house.build.depth and _meets(house, other.at.x, other.velocity.x, house.build.half() + other.build.half() + APART):
			return false
	for thing: InRow in house.get_tree().get_nodes_in_group(InRow.FILLS):
		if thing.row == row and _meets(house, (thing.fills.x + thing.fills.y) * 0.5, 0.0, (thing.fills.y - thing.fills.x) * 0.5 + house.build.half()):
			return false
	return true


# as near to x as the others in its row let it
static func fitting(house: WalkingHouse, herd: Array[WalkingHouse], x: float) -> float:
	var at := house.at
	var least := house.pasture.x
	var most := house.pasture.y
	for other in herd:
		if other == house or house.slips_past or other.slips_past or absf(other.at.y - at.y) > house.build.depth:
			continue
		var apart := house.build.half() + other.build.half() + APART
		if other.at.x > at.x:
			most = minf(most, other.at.x - apart)
		else:
			least = maxf(least, other.at.x + apart)
	return clampf(x, minf(least, at.x), maxf(most, at.x))


static func _meets(house: WalkingHouse, x: float, speed: float, apart: float) -> bool:
	var now := x - house.at.x
	var then := now + (speed - house.velocity.x) * CROSS_TIME
	return minf(now, then) < apart and maxf(now, then) > -apart
