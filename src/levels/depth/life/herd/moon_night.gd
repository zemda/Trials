class_name MoonNight
extends Node2D
# a clear night, the fog has sunk to a sheet over the water or is torn open. the fleets under a sheet leave their wakes in it

const LAKE: Array[StringName] = [&"lake", &"lake_thick", &"moon_at", &"moonlight", &"moon_face", &"moon_size", &"stars", &"starlight", &"billows", &"bows", &"opened"]
const BILLOWS := preload("res://levels/depth/life/herd/fog_noise.tres")
# the eye stays over it by so many px
const OVER := 60.0
# only roofs leave a wake, legs do not
const ROOFS := Vector2(110.0, 170.0)
# and from further away nobody sees it
const FAR := 1000.0

## px from the water to the top of the fog, over the x of the view, none without one
@export var lake: Curve
## px of way through it in which two thirds of a thing are gone
@export var lake_thick := 150.0
## how far a fog that does not lie below is torn open, over the x of the view
@export var opened: Curve
@export var starlight: Curve
@export var stars: Texture2D
@export var moon_face: Texture2D
## from the middle of the view, up is above 0
@export var moon_at := Vector2(-250.0, 165.0)
## px it has gone aside, over the x of the view
@export var moon_wanders: Curve
@export var moon_size := 22.0
@export var moonlight := Color(0.74, 0.84, 0.88)
@export var water := 648.0

var _now := Vector4(-1.0, -1.0, 0.0, 0.0)
var _share := 0.0
var _bows := PackedVector4Array()


func _ready() -> void:
	_bows.resize(8)
	_give(&"lake_thick", lake_thick)
	_give(&"moonlight", moonlight)
	_give(&"moon_face", moon_face)
	_give(&"moon_size", moon_size)
	_give(&"stars", stars)
	_give(&"billows", BILLOWS)
	_process(0.0)


func _exit_tree() -> void:
	if HerdAir.MATERIAL.get_shader_parameter(&"moon_face") == moon_face:
		for parameter in LAKE:
			_give(parameter, null)


func _process(_delta: float) -> void:
	var center := DepthPlane.view_center(get_viewport())
	var now := Vector4(minf(_over(lake, center.x), water - center.y - OVER), _over(starlight, center.x), _over(moon_wanders, center.x), _over(opened, center.x))
	if not now.is_equal_approx(_now):
		_now = now
		_give(&"lake", now.x)
		_give(&"starlight", now.y)
		_give(&"moon_at", moon_at + Vector2(now.z, 0.0))
		_give(&"opened", now.w)
	var share := smoothstep(ROOFS.x, ROOFS.y, now.x)
	if share > 0.0 or _share > 0.0:
		_leave_wakes(share)
	_share = share


func _over(curve: Curve, x: float) -> float:
	return curve.sample_baked(x) if curve != null else 0.0


func _leave_wakes(share: float) -> void:
	var count := 0
	for fleet: HerdFleet in get_children():
		for i in fleet.builds.size() if fleet.row < FAR else 0:
			if count < _bows.size():
				var bow := fleet.bow(i)
				_bows[count] = Vector4(bow.x, HousePainter.EYE / HousePainter.size_at(bow.y), bow.z, bow.w * share)
				count += 1
	_give(&"bows", _bows)


func _give(parameter: StringName, value: Variant) -> void:
	for look in HerdWeather.LOOKS:
		look.set_shader_parameter(parameter, value)
