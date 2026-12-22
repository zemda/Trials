class_name CaughtSwarm
extends MultiMeshInstance2D
## Many small things, each on a path of its own that its shader works out from the time of the air.
## Every one gets a point to start from and four numbers by chance.

const EVERYWHERE := AABB(Vector3(-1.0e6, -1.0e6, -1.0), Vector3(2.0e6, 2.0e6, 2.0))
## steps that fill a square evenly, however many points there are
const EVEN := Vector2(0.7548776662, 0.5698402910)

@export var count := 60
@export var area := Rect2(-450.0, -280.0, 900.0, 560.0)
## its picture around its point
@export var quad := Rect2(-8.0, -8.0, 16.0, 16.0)
@export var salt := 1

## used instead of the area when there are any
var points := PackedVector2Array()


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = salt
	var sheet := QuadMesh.new()
	sheet.size = Vector2(quad.size.x, -quad.size.y)
	sheet.center_offset = Vector3(quad.get_center().x, quad.get_center().y, 0.0)
	var many := MultiMesh.new()
	many.use_custom_data = true
	many.mesh = sheet
	many.custom_aabb = EVERYWHERE
	many.instance_count = count if points.is_empty() else points.size()
	for i in many.instance_count:
		many.set_instance_transform_2d(i, Transform2D(0.0, _point(i)))
		many.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), random.randf()))
	multimesh = many


func _point(i: int) -> Vector2:
	return points[i] if not points.is_empty() else area.position + area.size * (EVEN * (i + salt * 7)).posmod(1.0)
