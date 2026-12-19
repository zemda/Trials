extends MasterChain

const PLANK_OFFSET := Vector2(0.0, 11.0)

@export var plank_scene: PackedScene


func _ready() -> void:
	create_chain()
	var end := segments.back() as ChainSegment
	var plank := plank_scene.instantiate() as Plank
	add_child(plank)
	plank.global_position = end.global_position + PLANK_OFFSET
	plank.attach_to_chain(end)
