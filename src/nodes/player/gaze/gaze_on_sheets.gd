class_name GazeOnSheets
extends Node
## His look in the depth: tells the sheets of the vista above it where his eyes are and which half he looks at.

## s the light needs to come round with him
@export_range(0.01, 1.0) var sweep := 0.1

var _gaze: PlayerGaze
var _side := 1.0
var _planes: Array[VistaPlane] = []
# of every sheet
var _stones: Array[Array] = []


func _ready() -> void:
	# the sheets have moved with the view by then
	process_priority = 100
	for plane in get_parent().get_children():
		if plane is VistaPlane:
			var stones: Array[ShaderMaterial] = []
			for item: CanvasItem in plane.find_children("*", "CanvasItem", true, false):
				var stone := item.material as ShaderMaterial
				if stone != null and stone not in stones:
					stones.append(stone)
			_planes.append(plane)
			_stones.append(stones)


func _process(delta: float) -> void:
	if _gaze == null:
		_gaze = PlayerGaze.of(self)
		if _gaze == null:
			return
		_side = _gaze.side
	_side = move_toward(_side, _gaze.side, delta * 2.0 / sweep)
	var eyes := _gaze.eyes()
	for i in _planes.size():
		var there := _planes[i].behind(eyes)
		for stone: ShaderMaterial in _stones[i]:
			stone.set_shader_parameter(&"eyes", there)
			stone.set_shader_parameter(&"side", _side)
