class_name WarpSlack
extends MeshInstance2D
## the threads of a field that hangs: from comb to comb they sag, each as it likes, and sway

const STEPS := 14
const THICK := 1.0
## px between two threads
const PITCH := 2.4
## px each of them sags, and where along it is lowest
const SAG: Array[Vector2] = [
	Vector2(7.0, 0.46), Vector2(11.0, 0.55), Vector2(9.0, 0.38), Vector2(14.0, 0.5), Vector2(12.0, 0.62), Vector2(15.0, 0.42),
]
const LIGHT := Color("b5a58e")
const SHADE := Color("56494b")

## one for every width
static var _woven: Dictionary[int, ArrayMesh] = {}


func hang(width: int) -> void:
	if not _woven.has(width):
		_woven[width] = _weave(width)
	mesh = _woven[width]


static func _weave(width: float) -> ArrayMesh:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var along := PackedVector2Array()
	var order := PackedInt32Array()
	for thread in SAG.size():
		var colour := LIGHT.lerp(SHADE, thread / float(SAG.size() - 1))
		for step in STEPS + 1:
			var share := step / float(STEPS)
			var at := Vector2((share - 0.5) * width, thread * PITCH + _depth(share, SAG[thread]))
			if step > 0:
				var first := points.size()
				order.append_array([first - 2, first - 1, first, first, first - 1, first + 1])
			for side: float in [0.0, THICK]:
				points.append(at + Vector2(0.0, side))
				colours.append(colour)
				along.append(Vector2(sin(PI * share), thread / float(SAG.size())))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = along
	arrays[Mesh.ARRAY_INDEX] = order
	var woven := ArrayMesh.new()
	woven.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return woven


static func _depth(share: float, sag: Vector2) -> float:
	var side := share / sag.y if share < sag.y else (1.0 - share) / (1.0 - sag.y)
	return sag.x * (1.0 - (1.0 - side) * (1.0 - side))
