class_name PassingLand
extends Node2D
# what stands in the deep goes by while she walks over it

var _chapel: Chapel
var _planes: Array[WaterPlane] = []
var _last := 0.0


func _ready() -> void:
	_chapel = ChapelLight.find(self)
	_planes.assign(get_children())
	set_physics_process(_chapel != null)
	set_process(_chapel != null)


func _physics_process(_delta: float) -> void:
	_last = _chapel.gait.walked


func _process(_delta: float) -> void:
	var now := _chapel.gait.walked
	var gone := lerpf(minf(_last, now), now, Engine.get_physics_interpolation_fraction())
	for plane in _planes:
		plane.gone = gone
