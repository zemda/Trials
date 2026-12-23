class_name SinkingSkin
extends DepthLayer
# land that sinks wears the skin of the ground and takes its picture down with it, its water is at its own y

const UNDER := preload("res://levels/depth/life/herd/low_ground/goes_under.tres")

var _lands: Array[TileMapLayer] = []
var _homes := PackedVector2Array()
var _gone := PackedVector2Array()


func build(context: DepthContext) -> void:
	_lands.clear()
	_homes.clear()
	# a window in the menu lays only a strip of ground, which belongs to no room
	if context.ground.owner == null:
		return
	for sinking: Node2D in context.ground.owner.find_children("*", "SinkingLand", true, false):
		for land: TileMapLayer in sinking.find_children("*", "TileMapLayer", true, false):
			land.material = context.ground.material.duplicate()
			(land.material as ShaderMaterial).set_shader_parameter(&"water", sinking.global_position.y)
			land.use_parent_material = false
			for picture in land.get_children():
				if picture is Sprite2D:
					picture.material = UNDER
			_lands.append(land)
			_homes.append(land.global_position)
	_gone.resize(_lands.size())
	_gone.fill(Vector2.ZERO)


func _process(_delta: float) -> void:
	for i in _lands.size():
		var gone := _lands[i].global_position - _homes[i]
		if gone != _gone[i]:
			_gone[i] = gone
			(_lands[i].material as ShaderMaterial).set_shader_parameter(&"gone", gone)
