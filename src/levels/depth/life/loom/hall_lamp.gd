class_name HallLamp
extends Sprite2D
## The light of one lamp in the hall. It ducks under every beat of the beam, and once it does not come back.

@export var hours: HallHours
## picture and beat that put it out
@export var until := Vector2i(99, 0)
## how bright it is in the seconds after a beat
@export var ducks: Curve
## the same for its last beat
@export var goes_out: Curve
@export_range(0.0, 1.0) var flutter := 0.05
## sprites lit by the same flame have the same number
@export var flame := 1

var _time := 0.0
var _since := 0.0
var _after: Curve


func _ready() -> void:
	hours.struck.connect(_on_struck)
	hours.darkest.connect(_on_darkest)
	_time = flame * 2.7
	_burn(not hours.is_past(until))


func _process(delta: float) -> void:
	_time += delta
	var glow := 1.0 - flutter * (0.5 + 0.5 * sin(_time * 7.3) * sin(_time * 3.1))
	if _after != null:
		_since += delta
		glow *= _after.sample(_since)
		if _since >= _after.max_domain:
			_burn(_after == ducks)
			_after = null
	modulate = Color(glow, glow, glow)


func _on_struck() -> void:
	_after = goes_out if hours.is_past(until) else ducks
	_since = 0.0


# he comes back to a cloth he left half done
func _on_darkest() -> void:
	if _after != goes_out and hours.is_past(until):
		_burn(false)


func _burn(burns: bool) -> void:
	visible = burns
	set_process(burns)
