class_name StoneGrit
extends CPUParticles2D
## Grit runs over the floor ahead of a stone figure that comes from outside the picture, so it is seen coming too.

const FLOOR := 8.0
const INSIDE := 6.0

## px of floor to the right of this node
@export var length := 448.0
## px outside the picture from where one is still felt
@export var felt := 360.0

var _figures: Array[StoneFigure] = []


func _ready() -> void:
	# after the figures have gone their step
	process_physics_priority = 1
	for figure: StoneFigure in get_tree().get_nodes_in_group(StoneFigure.GROUP):
		var at := to_local(figure.global_position)
		if absf(at.y) < FLOOR and at.x > 0.0 and at.x < length:
			_figures.append(figure)


func _physics_process(_delta: float) -> void:
	var picture := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var nearest := felt
	var side := 0.0
	for figure in _figures:
		var x := figure.global_position.x
		var out := maxf(picture.position.x - x, x - picture.end.x)
		if figure.pace > 0.0 and out > 0.0 and out < nearest:
			nearest = out
			side = signf(x - picture.get_center().x)
	emitting = side != 0.0
	if emitting:
		global_position.x = picture.end.x - INSIDE if side > 0.0 else picture.position.x + INSIDE
		direction.x = -side
