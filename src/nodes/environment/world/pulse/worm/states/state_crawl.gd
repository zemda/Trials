extends WormState


func update(delta: float) -> void:
	worm.crawl(worm.speed, delta)


func _transition() -> int:
	return states.YIELD if worm.room_ahead < Worm.SHIES else states.NONE
