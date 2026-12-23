class_name DrownedStreet
extends ScreenQuad

const HOUSES := preload("res://levels/depth/life/herd/house_material.tres")
const SHARED: Array[StringName] = [&"street_first", &"street_gap", &"street_kerbs", &"street_between", &"street_color"]
const BELL := &"street_bell"
const SILENT := Vector2(0.0, 1.0e6)
const DIES_AWAY := 6000.0

## world y from which and down to which it is drawn
@export var top := 300.0
@export var bottom := 1.0e4

var _bell := SILENT


func _init() -> void:
	add_to_group(BellWave.HEARERS)


func _ready() -> void:
	shader_material = material
	super()
	set_instance_shader_parameter(&"between", Vector2(top, bottom))
	for parameter in SHARED:
		HOUSES.set_shader_parameter(parameter, shader_material.get_shader_parameter(parameter))
	_tell()


func _exit_tree() -> void:
	for parameter in SHARED:
		HOUSES.set_shader_parameter(parameter, null)
	HOUSES.set_shader_parameter(BELL, null)


func build(_context: DepthContext) -> void:
	pass


func ring_passes(from: Vector2, _was: float, now: float, _what: BellWave.Call) -> bool:
	_bell = Vector2(from.x, now)
	return true


func _process(delta: float) -> void:
	super(delta)
	shader_material.set_shader_parameter(&"eye", HouseRows.eye())
	if _bell.y < DIES_AWAY:
		_bell.y += BellWave.SPEED * delta
		_tell()


func _tell() -> void:
	shader_material.set_shader_parameter(BELL, _bell)
	HOUSES.set_shader_parameter(BELL, _bell)
