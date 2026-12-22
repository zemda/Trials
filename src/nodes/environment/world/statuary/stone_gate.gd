class_name StoneGate
extends SwitchBarrier
## a stone gate that takes a moment before it falls, stops on the shoulders of whoever stands under it and stays there

## s before it falls
@export var wait := 0.5
## px per s
@export var fall := 80.0

var _waited := 0.0
var _figures: Array[Node] = []


func _ready() -> void:
	add_to_group(StoneFigure.WALLS)
	step_ticks = maxi(1, roundi(16.0 * Engine.physics_ticks_per_second / fall))
	super()
	_figures = get_tree().get_nodes_in_group(StoneFigure.GROUP)


func _physics_process(delta: float) -> void:
	_waited = 0.0 if _input.wanted() else _waited + delta
	super(delta)


func reset() -> void:
	_waited = 0.0
	super()


func wall_rect() -> Rect2:
	return Rect2(global_position, Vector2(_across, length_px()))


func _blocked(next_length: int) -> bool:
	if _waited < wait:
		return true
	var next := _rect(next_length)
	next.position += global_position
	var borne := false
	for figure: StoneFigure in _figures:
		if figure.under(next):
			figure.bear(next.get_center().x)
			borne = true
	return borne or super(next_length)
