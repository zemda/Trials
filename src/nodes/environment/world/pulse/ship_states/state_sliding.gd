extends ShipState
## He is out, the hull slides after him into the hole he left by.

const PULL := 1600.0

var _speed := 0.0


func _enter() -> void:
	_speed = 0.0


func update(delta: float) -> void:
	var left := ship.far_end() - ship.corks_at
	if left <= 0.0:
		return
	_speed += PULL * delta
	var step := minf(_speed * delta, left)
	ship.move(ship.pose.translated(Vector2(-step, 0.0)), 0.0)
	if step >= left:
		ship.hit(ship.tip(ship.pose))
		ship.corked.emit()
