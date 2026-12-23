class_name NearLeg
extends Node2D
## A near leg once more, in front of him. It opens around him unless its foot comes down.

const PASSES := &"passes"
const Z := 2
# share of a step from which the foot comes down
const FALLS := 1.0 - HouseFoot.STAMP * 1.6
# s
const OPENS := 0.1

var _figure: HouseFigure
var _foot: HouseFoot
var _side := 0
var _open := 1.0


func _init(figure: HouseFigure, foot: HouseFoot, side: int) -> void:
	_figure = figure
	_foot = foot
	_side = side
	z_index = Z
	z_as_relative = false
	use_parent_material = true


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var player := GameManager.get_player()
	# the foot that killed him stays on him
	if player != null and not player.is_dead:
		var falls := _foot.swings and _foot.progress() > FALLS
		_open = 0.0 if falls else move_toward(_open, 1.0, delta / OPENS)
		var him := HouseRows.him() + player.body_rect().get_center() - player.global_position
		set_instance_shader_parameter(PASSES, Vector3(him.x, him.y, _open))
	queue_redraw()


func _draw() -> void:
	_figure.paint_leg(self, _side)
