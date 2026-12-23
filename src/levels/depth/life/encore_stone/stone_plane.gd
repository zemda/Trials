class_name StonePlane
extends DepthPlane
## People of stone on one plane behind him, they change only while no lamp falls on them.

const THERE := &"there"
## s until the dark has taken somebody, and given back
const FADE := 0.2
const LONG_AGO := 60.0
## px from the middle of the view
const OUT_OF_VIEW := 620.0

@export var light: LampLight
## s of dark before one of them moves, another for each
@export var patience := Vector2(0.25, 0.7)

var _stones: Array[CityStone] = []
var _dark := PackedFloat32Array()


func _enter_tree() -> void:
	super()
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	super()
	_stones.assign(find_children("*", "CityStone"))
	_dark.resize(_stones.size())
	_dark.fill(LONG_AGO)


func _physics_process(delta: float) -> void:
	var middle := view_center(get_viewport())
	for i in _stones.size():
		var stone := _stones[i]
		var at := middle + (stone.position - middle) * depth_scale
		if absf(at.x - middle.x) > OUT_OF_VIEW:
			continue
		if light.falls_on(at + stone.heart, stone.girth):
			if _dark[i] > 0.0:
				_dark[i] = 0.0
				stone.set_instance_shader_parameter(THERE, 1.0)
		else:
			_wait(i, stone, delta)


func _wait(i: int, stone: CityStone, delta: float) -> void:
	var before := _dark[i]
	var goes := lerpf(patience.x, patience.y, fmod(i * 0.618, 1.0)) + FADE
	if before > goes + FADE or (before <= goes and not stone.can_change()):
		return
	_dark[i] += delta
	if before <= goes and _dark[i] > goes:
		stone.change()
	stone.set_instance_shader_parameter(THERE, minf(absf(_dark[i] - goes) / FADE, 1.0))
