class_name TurnedFigure
extends PuppetFigure

const REACH := 16.0
const LIFTS := 16.0
const BOTTOMLESS := 1e6

var mirror := Transform2D.IDENTITY
var behind := 0.0
var rest := -INF

var _behind_before := 0.0


func pull(to: Vector2) -> void:
	_behind_before = behind
	super(Vector2(to.x, maxf(to.y, rest)))


func show_down_to(y: float) -> void:
	_hand.set_instance_shader_parameter(&"down_to", minf(y, BOTTOMLESS))


func rest_on(floor_y: float, place: Vector2) -> void:
	behind = 0.0
	var to := maxf(floor_y + REACH, place.y + hangs_from.y)
	rest = to if is_inf(rest) else lerpf(rest, to, 1.0 - exp(-LIFTS / Engine.physics_ticks_per_second))


func _process(delta: float) -> void:
	super(delta)
	if visible:
		global_transform = mirror * global_transform


func _place_shown(fraction: float) -> void:
	_shown.carry(Vector2(0.0, lerpf(_behind_before, behind, fraction)))
