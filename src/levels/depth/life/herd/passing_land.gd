class_name PassingLand
extends Node2D
# what stands in the deep goes by while she walks over it or the herd gallops

# px it has gone by
var gone := 0.0

var _chapel: Chapel
var _gallop: SlidingLand
var _planes: Array[WaterPlane] = []
var _last := 0.0
var _now := 0.0


func _init() -> void:
	# after what moves it, before the weather asks
	process_physics_priority = 10
	process_priority = -1


func _ready() -> void:
	_chapel = ChapelLight.find(self)
	_gallop = SlidingLand.find(self)
	_planes.assign(get_children())
	set_physics_process(_chapel != null or _gallop != null)
	set_process(is_physics_processing())


func _physics_process(_delta: float) -> void:
	_last = _now
	_now = _gallop.gone if _gallop != null else _chapel.gait.walked


func _process(_delta: float) -> void:
	gone = lerpf(minf(_last, _now), _now, Engine.get_physics_interpolation_fraction())
	for plane in _planes:
		plane.gone = gone
