class_name StonePlate
extends SwitchPlate

const SLAB: Texture2D = preload("res://assets/sprites/world/statuary/plate_slab.svg")
const SLAB_DOWN: Texture2D = preload("res://assets/sprites/world/statuary/plate_slab_down.svg")
const BONE := Color(0.9, 0.85, 0.74)
const CHAIN: Texture2D = preload("res://assets/sprites/world/statuary/chain_run.svg")


func _init() -> void:
	super()
	child_entered_tree.connect(_lay_chain)


func _paint() -> void:
	super()
	_button.texture = SLAB_DOWN if _trigger.on else SLAB
	_button.size.y = _button.texture.get_height()
	_glyph.self_modulate = BONE


# a chain in the paving, not a dashed line
func _lay_chain(child: Node) -> void:
	var line := child as Line2D
	if line == null:
		return
	line.texture = CHAIN
	line.width = CHAIN.get_height()
