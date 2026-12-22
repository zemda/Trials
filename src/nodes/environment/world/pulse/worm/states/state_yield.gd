extends WormState
## backs away from a half that comes towards it


func update(delta: float) -> void:
	worm.crawl(-worm.speed if worm.room_ahead < Worm.SHIES else 0.0, delta)


func _transition() -> int:
	return states.CRAWL if worm.room_ahead == INF else states.NONE
