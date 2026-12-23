extends WeaverState
## a leg goes up to the beam and pulls, the loom runs

## in tiles, from the floor under her
@export var beam := Vector2(5.0, 25.0)
@export var pulls_to := Vector2(4.0, 20.0)
@export var reaches := 0.5
@export var takes := 0.14

var _time := 0.0
var _leg: WeaverLeg


func _enter() -> void:
	_time = 0.0
	_leg = weaver.nearest_leg(beam * Vector2(Weaver.TILE, -Weaver.TILE))
	_leg.reach(beam * Vector2(Weaver.TILE, -Weaver.TILE), 3.0, 0.8)
	weaver.cue.say(&"pull")


func update(delta: float) -> void:
	_time += delta
	if _time >= reaches:
		_leg.reach(pulls_to * Vector2(Weaver.TILE, -Weaver.TILE), 9.0, 0.9)
	if _time >= reaches + takes:
		weaver.shudder(-70.0)
		weaver.pulled.emit()


func _exit() -> void:
	_leg.go_home()


func _transition() -> int:
	return states.HANGS if _time >= reaches + takes else states.NONE
