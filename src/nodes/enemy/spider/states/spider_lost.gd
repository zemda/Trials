class_name SpiderLost
extends SpiderState


func _enter() -> void:
	spider.body_center = spider.home
	spider.body.hang(spider.home, 0.0, 0.0)
	spider.body.reach_spread(0.0)
	spider.legs.release_all()
	spider.body.plant_on_targets()
	spider.body.place_hips()
	spider.body.pick_sides(true, false, 0.0)


func update(delta: float) -> void:
	var body := spider.body
	spider.body_center = spider.home
	body.hang(spider.home, 0.0, delta)
	body.reach_spread(spider.state_time)
	spider.legs.update_free(body.targets, body.hub, 10.0, delta, false)
	body.place_hips()
	body.pick_sides(false, false, delta)
