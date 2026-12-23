class_name SpiderMode
extends RefCounted

var name := ""


func fits(_spider: Spider, _map: TileMapLayer) -> bool:
	return true


func prepare(_spider: Spider, _map: TileMapLayer) -> bool:
	return true


func patrols() -> bool:
	return false


func swings() -> bool:
	return false


func sense(_spider: Spider, _walking: bool) -> StringName:
	return &"NONE"


func reach(_spider: Spider) -> float:
	return 0.0


func probe_depth(_spider: Spider, limit: float) -> float:
	return limit


func launch(_spider: Spider) -> bool:
	return false
