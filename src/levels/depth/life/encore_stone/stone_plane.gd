class_name StonePlane
extends DepthPlane
## People of stone on one plane behind him, they change only while no lamp falls on them.

const THERE := &"there"
## s until the dark has taken somebody, and given back
const FADE := 0.2
const LONG_AGO := 60.0
## a giant keeps this much of itself while it turns, takes that long over it, and his light sinks in it for so long
const DIM := 0.42
const GIANT_FADE := 0.5
const GLOWS := 0.9
const GLOW := 1.1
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
	var is_giant := stone.is_giant()
	var fade := GIANT_FADE if is_giant else FADE
	var goes := lerpf(patience.x, patience.y, fmod(i * 0.618, 1.0)) + fade + (GLOWS if is_giant else 0.0)
	if before > goes + fade or (before <= goes and not stone.can_change()):
		return
	_dark[i] += delta
	if before <= goes and _dark[i] > goes:
		stone.change()
	var there := minf(absf(_dark[i] - goes) / fade, 1.0)
	if is_giant:
		var glow := smoothstep(0.0, light.sweep, _dark[i]) * (1.0 - smoothstep(light.sweep, GLOWS, _dark[i]))
		there = lerpf(DIM, 1.0, smoothstep(0.0, 1.0, there)) + GLOW * glow
	stone.set_instance_shader_parameter(THERE, there)
