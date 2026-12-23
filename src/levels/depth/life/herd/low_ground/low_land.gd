class_name LowLand
extends ScreenQuad

const HOUSES := preload("res://levels/depth/life/herd/house_material.tres")
# s after the toll until the water comes, s it takes
const HOLDS := 4.0
const COMES := 18.0
const RING_FADES := 2600.0

## one of the looks of the weather
@export var look: ShaderMaterial
## x of the view right of which the water has all of it
@export var ends := 2100.0

@export_storage var woken := false

var _since := 0.0
var _under := -1.0


func _init() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(BellWave.HEARERS)


func _ready() -> void:
	shader_material = look
	super()
	reset()


func _exit_tree() -> void:
	HOUSES.set_shader_parameter(&"mirrors", null)


func build(_context: DepthContext) -> void:
	pass


func reset() -> void:
	_since = HOLDS if woken else 0.0
	look.set_shader_parameter(&"ring_shine", 0.0)
	set_physics_process(woken)


func ring_passes(from: Vector2, _was: float, now: float, what: BellWave.Call) -> bool:
	look.set_shader_parameter(&"ring", Vector3(from.x, from.y, now))
	look.set_shader_parameter(&"ring_shine", maxf(1.0 - now / minf(RING_FADES, maxf(BellWave.FADES, what.reach)), 0.0))
	woken = true
	set_physics_process(true)
	return false


func _physics_process(delta: float) -> void:
	_since += delta
	if _since > HOLDS + COMES:
		set_physics_process(false)


func _process(_delta: float) -> void:
	var x := DepthPlane.view_center(get_viewport()).x
	var under := maxf(clampf((_since - HOLDS) / COMES, 0.0, 1.0), smoothstep(ends - 600.0, ends, x))
	if under != _under:
		_under = under
		look.set_shader_parameter(&"under", under)
		HOUSES.set_shader_parameter(&"mirrors", smoothstep(0.1, 0.8, under))
