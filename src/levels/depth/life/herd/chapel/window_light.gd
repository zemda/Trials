class_name WindowLight
extends DepthPlane

const HOUSES: ShaderMaterial = preload("res://levels/depth/life/herd/house_material.tres")
const FLARE := 0.9

## both ends of the row of windows as she stands, z behind the play plane
@export var from := Vector3(0.0, -128.0, 208.0)
@export var to := Vector3(432.0, -128.0, 208.0)
@export var light: ChapelLight
## a lamp of its own when it has no light, its row of windows stands in the world then
@export var lamp := Vector3.ZERO
## of the light when a bell has rung her windows
@export var flares := 0.7
## share of it by how many of her knees are gone
@export var by_knees := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
## what stands behind the play plane is lit too
@export var lights_things := false

var _share := 0.0
var _looks: Array[ShaderMaterial] = []


func _ready() -> void:
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, ScreenQuad.EVERYWHERE)
	_looks.append(material)
	if lights_things:
		_looks.append(HOUSES)
	super()


func _physics_process(delta: float) -> void:
	var goal := by_knees[light.chapel.count()] * light.stays if light != null else 1.0
	_share = move_toward(_share, goal, delta * FLARE)


func _follow_view() -> void:
	if light != null and light.chapel == null:
		return
	var shine := _share * (1.0 + flares * light.flare) if light != null else _share
	visible = shine > 0.01
	var center := view_center(get_viewport())
	var one := _seen(from, center)
	var two := _seen(to, center)
	var source := _seen(light.lamp() if light != null else lamp, center)
	for look in _looks:
		look.set_shader_parameter(&"lamp", source)
		look.set_shader_parameter(&"sill", Vector4(one.x, one.y, two.x, two.y))
		look.set_shader_parameter(&"shine", shine)
		look.set_shader_parameter(&"lit_from", 170.0 - HouseRows.eye())


func _seen(spot: Vector3, center: Vector2) -> Vector2:
	if light != null:
		return light.seen(spot, center)
	return center + (Vector2(spot.x, spot.y) - center) * HousePainter.size_at(spot.z)


func _exit_tree() -> void:
	super()
	if lights_things:
		HOUSES.set_shader_parameter(&"shine", 0.0)


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1.0, 1.0), Color.WHITE)
