extends FSMState

const BOB := 3.0
const BOB_TIME := 1.8
# px it comes to meet him, and how fast
const MEETS := 48.0
const PADDLES := 160.0
const NEAR := 240.0

var _rest := 0.0
var _time := 0.0


func _enter() -> void:
	_rest = (host as CalfHerding).calf.position.x
	_time = 0.0


func update(delta: float) -> void:
	var calf := (host as CalfHerding).calf
	var player := GameManager.get_player()
	_time += delta
	calf.lift = BOB * sin(TAU * _time / BOB_TIME)
	var to := calf.at.x
	if not player.is_on_floor() and absf(player.global_position.x - _rest) < NEAR:
		to = clampf(player.global_position.x, _rest - MEETS, _rest + MEETS)
	elif WalkingHouse.mount() != calf:
		to = _rest
	calf.lead(move_toward(calf.at.x, to, PADDLES * delta), delta)
