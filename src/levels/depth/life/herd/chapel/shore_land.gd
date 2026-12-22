class_name ShoreLand
extends Node2D
# the land she kneels down on comes out of the fog with its shore

const CLEARS := 1.6

## of the shore, its picture starts in the corner
@export var ground: ShaderMaterial
@export var corner := Vector2(1168.0, 400.0)

var _shore: ChapelShore
var _planes: Array[WaterPlane] = []


func _ready() -> void:
	hide()
	_planes.assign(get_children().filter(func(child: Node) -> bool: return child is WaterPlane))
	var chapel := ChapelLight.find(self)
	set_process(chapel != null)
	if chapel != null:
		_shore = chapel.shore
		_shore.material = ground
		_shore.use_parent_material = false


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0, delta / CLEARS) if _shore.visible else 0.0
	visible = _shore.visible
	if not visible:
		return
	ground.set_shader_parameter(&"corner", corner + Vector2(_shore.position.x, 0.0))
	for plane in _planes:
		plane.gone = -_shore.position.x
