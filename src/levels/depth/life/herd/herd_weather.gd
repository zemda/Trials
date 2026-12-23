class_name HerdWeather
extends Node
# fog and its lamps for everything that stands in it

const LOOKS: Array[ShaderMaterial] = [HerdAir.MATERIAL, HerdMist.MATERIAL, preload("res://levels/depth/life/herd/house_material.tres")]
const USUAL_RAMP := preload("res://levels/depth/life/herd/fog_ramp.tres")
const PARAMETERS: Array[StringName] = [&"thick", &"hour", &"lamps", &"lamp_colors", &"moon_color", &"clouds", &"gale", &"scud", &"swell", &"land"]

## two lines of fog from high to low, one for each hour
@export var ramp: Texture2D
## 0 to 1 over the x of the view
@export var hours: Curve
@export var thick := 300.0
## px over the x of the view, instead of thick
@export var thickness: Curve
@export var moon := Color.BLACK
@export var clouds := 0.0
## px a second the clouds race by
@export var gale := 0.0
## low clouds that drive before what is far
@export var scud := 0.0
## white water on the waves
@export var swell := 0.0
## fog and waves run with it
@export var land: PassingLand
## what else lies in this fog
@export var looks: Array[ShaderMaterial] = []

var _hour := -1.0
var _lamps := PackedVector4Array()
var _colors := PackedColorArray()


func _ready() -> void:
	_give(&"fog_ramp", ramp)
	_give(&"thick", thick)
	_give(&"moon_color", moon)
	_give(&"clouds", clouds)
	_give(&"gale", gale)
	_give(&"scud", scud)
	_give(&"swell", swell)
	_lamps.resize(get_child_count())
	_colors.resize(get_child_count())
	_process(0.0)


func _exit_tree() -> void:
	if LOOKS[0].get_shader_parameter(&"fog_ramp") != ramp:
		return
	_give(&"fog_ramp", USUAL_RAMP)
	for parameter in PARAMETERS:
		_give(parameter, null)


func _process(_delta: float) -> void:
	var x := DepthPlane.view_center(get_viewport()).x
	if thickness != null and not is_equal_approx(thickness.sample_baked(x), thick):
		thick = thickness.sample_baked(x)
		_give(&"thick", thick)
	var hour := hours.sample_baked(x)
	if not is_equal_approx(hour, _hour):
		_hour = hour
		_give(&"hour", 0.25 + 0.5 * hour)
	if land != null:
		_give(&"land", land.gone)
	var changed := false
	for i in _lamps.size():
		var lamp: FogLamp = get_child(i)
		var place := Vector4(lamp.position.x, lamp.position.y, lamp.row - HouseRows.eye(), lamp.reach)
		var color := lamp.shine()
		changed = changed or place != _lamps[i] or color != _colors[i]
		_lamps[i] = place
		_colors[i] = color
	if changed:
		_give(&"lamps", _lamps)
		_give(&"lamp_colors", _colors)


func _give(parameter: StringName, value: Variant) -> void:
	for look in LOOKS:
		look.set_shader_parameter(parameter, value)
	for look in looks:
		look.set_shader_parameter(parameter, value)
