class_name CalfHome
extends Node
## it waits on the bank, walks beside him and lies down where its pasture ends

const SITS := 34.0
const RISES := 70.0
# px, he has to come this near before it gets up
const NEAR := 330.0
const AHEAD := 290.0
const THERE := 6.0

@export var chapel: Chapel
@export var calf: WalkingHouse
## seconds after she has begun to kneel, and until the fog has let it go
@export var comes := 2.3
@export var clears := 1.1

var _since := -1.0
var _follows := false


func _init() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	chapel.kneels.connect(func() -> void: _since = 0.0)
	reset()


func reset() -> void:
	_since = -1.0
	_follows = false
	calf.hide()
	calf.modulate.a = 0.0
	calf.lift = -SITS
	calf.set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _since < 0.0:
		return
	_since += delta
	if _since < comes:
		return
	calf.set_physics_process(true)
	calf.show()
	calf.modulate.a = smoothstep(comes, comes + clears, _since)
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var him := player.global_position.x
	if not _follows and absf(calf.at.x - him) < NEAR:
		_follows = true
		calf.called.emit()
	if _follows:
		calf.heel(clampf(him + AHEAD, calf.at.x, calf.pasture.y))
	var lies := not _follows or absf(calf.at.x - calf.pasture.y) < THERE
	calf.lift = move_toward(calf.lift, -SITS if lies else 0.0, RISES * delta)
