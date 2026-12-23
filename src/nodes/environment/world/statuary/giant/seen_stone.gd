class_name SeenStone
extends Node2D
## The part of the giant that never moves: what he looks at lies in his light, the rest behind his back in the dark.

const SIDE := &"side"
const MOST := &"most"
## s until a stone behind his back has gone dark
const FADE := 0.3

@export var stones: Array[Sprite2D] = []
## how bright it gets, less than the hands so that they and he stand out before it
@export_range(0.0, 1.0) var most := 0.6
## s the light needs to come round with him, as long as that on the planes
@export_range(0.01, 1.0) var sweep := 0.1

var _gaze: PlayerGaze
var _side := 1.0
# far behind the play plane it stands on a sheet
var _sheet: VistaPlane


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_sheet = get_viewport() as VistaPlane
	_side = _gaze.side
	for stone in stones:
		stone.set_instance_shader_parameter(GiantHand.LOOK, 1.0)
		stone.set_instance_shader_parameter(MOST, most)


func _process(delta: float) -> void:
	_side = move_toward(_side, _gaze.side, delta * 2.0 / sweep)
	var eyes := _gaze.eyes() if _sheet == null else _sheet.behind(_gaze.eyes())
	for stone in stones:
		stone.set_instance_shader_parameter(SIDE, _side)
		stone.set_instance_shader_parameter(GiantHand.EYES, eyes)
