class_name StonePlate
extends SwitchPlate

const SLAB: Texture2D = preload("res://assets/sprites/world/statuary/plate_slab.svg")
const SLAB_DOWN: Texture2D = preload("res://assets/sprites/world/statuary/plate_slab_down.svg")
const BONE := Color(0.9, 0.85, 0.74)
## what its bronze is when nothing burns and when all of it does
const COLD := Color(0.5, 0.42, 0.33, 0.8)
const GLOW := Color(0.94, 0.7, 0.4)
const CHAIN: Texture2D = preload("res://assets/sprites/world/statuary/chain_run.svg")


func _init() -> void:
	super()
	child_entered_tree.connect(_lay_chain)
	weighed.connect(_warm)


func _ready() -> void:
	super()
	_trigger.cables.off = COLD
	_trigger.cables.lit = GLOW


func _paint() -> void:
	super()
	_glyph.modulate = GLOW if _trigger.on else Color.WHITE
	_button.texture = SLAB_DOWN if _trigger.on else SLAB
	_button.size.y = _button.texture.get_height()
	_glyph.self_modulate = BONE


# with each lamp the chain gets warmer
func _warm(weight: int) -> void:
	_trigger.cables.off = COLD.lerp(GLOW, 0.6 * weight / needs)
	_trigger.cables.paint(_trigger.on)


# a chain in the paving, not a dashed line
func _lay_chain(child: Node) -> void:
	var line := child as Line2D
	if line == null:
		return
	line.texture = CHAIN
	line.width = CHAIN.get_height()
