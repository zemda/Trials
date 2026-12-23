class_name SinkingSkin
extends DepthLayer
# land that sinks wears the skin of the ground and takes its picture down with it

var _lands: Array[TileMapLayer] = []
var _homes := PackedVector2Array()
var _gone := PackedVector2Array()


func build(context: DepthContext) -> void:
	_lands.clear()
	_homes.clear()
	for sinking in context.ground.owner.find_children("*", "SinkingLand", true, false):
		for land: TileMapLayer in sinking.find_children("*", "TileMapLayer", true, false):
			land.material = context.ground.material.duplicate()
			land.use_parent_material = false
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
