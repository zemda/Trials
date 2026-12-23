class_name HouseFloor
extends DepthLayer
## Polished ground: before the play plane it goes on with the floor of the house, and who stands on it stands on his head in it.

const VIEW := &"view_center"
const BASE := &"base"

@export var house: VistaPlane
## left, level, right, px it is seen to go down
@export var floors: PackedVector4Array

@onready var _ground: ColorRect = $Ground
@onready var _paint := _ground.material as ShaderMaterial


func build(context: DepthContext) -> void:
	_paint.set_shader_parameter(&"house", house.get_texture())
	_paint.set_shader_parameter(&"floors", floors)
	if context.shapes != null:
		context.shapes.lay_on(_paint)


func _follow_view() -> void:
	if not is_node_ready():
		return
	var view := view_rect(get_viewport())
	var level := _level_in(view)
	visible = level < INF and house.render_target_update_mode != SubViewport.UPDATE_DISABLED
	if not visible:
		return
	_ground.position = Vector2(view.position.x, level)
	_ground.size = Vector2(view.size.x, view.end.y - level)
	_paint.set_shader_parameter(BASE, house.base)
	_paint.set_shader_parameter(VIEW, view.get_center())


## the lowest floor the eye looks down on
func _level_in(view: Rect2) -> float:
	var found := INF
	for each in floors:
		if each.x < view.end.x and each.z > view.position.x and each.y < view.end.y and each.y > view.get_center().y and (found == INF or each.y > found):
			found = each.y
	return found
