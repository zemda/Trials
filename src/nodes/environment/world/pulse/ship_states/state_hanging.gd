extends ShipState

const SLACK := 10.0
const SLACK_TIME := 0.22

var _clock := 0.0


func _enter() -> void:
	_clock = 0.0


func update(delta: float) -> void:
	if _clock >= SLACK_TIME:
		return
	_clock = minf(_clock + delta, SLACK_TIME)
	ship.move(Transform2D(0.0, Vector2(0.0, -SLACK * ease(_clock / SLACK_TIME, 0.4))), 0.0)


func _transition() -> int:
	return states.STERN if ship.is_turned_in_her_hall() and ship.player_at() < ship.stern_at else states.NONE
