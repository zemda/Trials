extends FSMState

const BOB := 3.0
const BOB_TIME := 1.8
# px it comes to meet him, and how fast
const MEETS := 48.0
const PADDLES := 160.0
const NEAR := 240.0
# the same for one that stands up under him, s that takes, px it lies lower than its floor
const COMES := 440.0
const STANDS_UP := 0.75
const DRAUGHT := 6.0

var _rest := 0.0
var _time := 0.0
var _up := 0.0


func _enter() -> void:
	_rest = (host as CalfHerding).calf.position.x
	_time = 0.0
	_up = 0.0
	_float()


func update(delta: float) -> void:
	var calf := (host as CalfHerding).calf
	var player := GameManager.get_player()
	_time += delta
	var flies := not player.is_on_floor() and absf(player.global_position.x - _rest) < COMES
	_up = move_toward(_up, float(flies or WalkingHouse.mount() == calf), delta / STANDS_UP)
	_float()
	var to := calf.at.x
	if not player.is_on_floor() and absf(player.global_position.x - _rest) < NEAR:
		to = clampf(player.global_position.x, _rest - MEETS, _rest + MEETS)
	elif WalkingHouse.mount() != calf:
		to = _rest
	calf.lead(move_toward(calf.at.x, to, PADDLES * delta), delta)


func _float() -> void:
	var calf := (host as CalfHerding).calf
	calf.lift = BOB * sin(TAU * _time / BOB_TIME)
	if calf.wades:
		calf.lift = lerpf(calf.lift - calf.build.stands - DRAUGHT, 0.0, smoothstep(0.0, 1.0, _up))
