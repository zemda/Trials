class_name SeenStone
extends Node2D

const SIDE := &"side"
const MOST := &"most"
const FADE := 0.3

@export var stones: Array[Sprite2D] = []
## how bright it gets, less than the hands so that they and he stand out before it
@export_range(0.0, 1.0) var most := 0.6

var _gaze: PlayerGaze
var _sheet: VistaPlane


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_sheet = get_viewport() as VistaPlane
	for stone in stones:
		stone.set_instance_shader_parameter(GiantHand.LOOK, 1.0)
		stone.set_instance_shader_parameter(MOST, most)


func _process(_delta: float) -> void:
	var eyes := _gaze.eyes() if _sheet == null else _sheet.behind(_gaze.eyes())
	for stone in stones:
		stone.set_instance_shader_parameter(SIDE, _gaze.light_side)
		stone.set_instance_shader_parameter(GiantHand.EYES, eyes)
