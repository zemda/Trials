class_name SpiderSwingMode
extends SpiderMode


func fits(spider: Spider, _map: TileMapLayer) -> bool:
	return spider.surface_normal.y >= Spider.CEILING


func swings() -> bool:
	return true
