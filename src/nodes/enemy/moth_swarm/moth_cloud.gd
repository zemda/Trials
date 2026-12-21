class_name MothCloud
extends MultiMeshInstance2D

const KIT_KEY: StringName = &"moth"
const MOTH: Texture2D = preload("res://assets/sprites/enemy/moth/moth.svg")
const DENSITY_BIAS := 1.6

## a ghost copy takes its clock from the recording instead of running it
var driven := false
var _spread := 44.0
var _clock := 0.0
var _phases: Array[Vector4] = []
var _reach: PackedFloat32Array = []


func setup(count: int, spread: float) -> void:
	_spread = spread
	texture = MapKit.texture_for(self, KIT_KEY, MOTH)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = CanvasItemMaterial.new()
	(material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var quad := QuadMesh.new()
	quad.size = texture.get_size()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.mesh = quad
	multimesh.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for i in count:
		var fraction := (float(i) + 0.5) / count
		_reach.append(pow(fraction, DENSITY_BIAS))
		_phases.append(Vector4(rng.randf() * TAU, rng.randf() * TAU, rng.randf_range(1.4, 2.6), rng.randf_range(1.1, 2.2)))
	_place()


func clock() -> float:
	return _clock


func moth_count() -> int:
	return _reach.size()


func spread() -> float:
	return _spread


func seek(time: float) -> void:
	_clock = time
	_place()


func _process(delta: float) -> void:
	if driven:
		return
	_clock += delta
	_place()


func _place() -> void:
	for i in multimesh.instance_count:
		var phase := _phases[i]
		var reach := _reach[i] * _spread
		var offset := Vector2(sin(_clock * phase.z + phase.x), cos(_clock * phase.w + phase.y)) * reach
		var flap := 0.35 + 0.65 * absf(sin(_clock * 17.0 + phase.x * 3.0))
		multimesh.set_instance_transform_2d(i, Transform2D(0.0, Vector2(1.0, flap), 0.0, offset.round()))
