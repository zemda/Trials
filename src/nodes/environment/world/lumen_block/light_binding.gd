class_name LightBinding
extends PhaseBinding
## lumen blocks are solid while their cell is inside the radius of a lit lantern

const KIT_KEY: StringName = &"lumen"
const GHOST_KEY: StringName = &"lumen_ghost"
const SOLID_ART: Texture2D = preload("res://assets/sprites/world/lumen_block/solid.svg")
const GHOST_ART: Texture2D = preload("res://assets/sprites/world/lumen_block/ghost.svg")
const TILE := 16

var _blocks: Dictionary[PhaseBlock, bool] = {}
var _instant := true


func _init() -> void:
	super()
	process_physics_priority = 900


func _ready() -> void:
	register_existing()
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func register(block: PhaseBlock) -> void:
	if block.cells != Vector2i.ONE:
		_split.call_deferred(block)
		return
	if _blocks.has(block):
		return
	_blocks[block] = false
	block.tree_exiting.connect(_forget.bind(block), CONNECT_ONE_SHOT)
	block.set_skin(_skin(block))
	block.apply(1, true)


func _physics_process(_delta: float) -> void:
	var lanterns := get_tree().get_nodes_in_group("light_source")
	for block in _blocks:
		var lit := false
		var steady := false
		for lantern: Lantern in lanterns:
			if lantern.is_lit() and block.global_position.distance_to(lantern.light_position()) <= lantern.radius:
				lit = true
				steady = steady or not lantern.is_dying()
		if lit != _blocks[block]:
			_blocks[block] = lit
			block.apply(0 if lit else 1, _instant)
		block.set_warn(lit and not steady)
	_instant = false


func _skin(block: PhaseBlock) -> Array[Texture2D]:
	var solid := MapKit.texture_for(block, KIT_KEY, SOLID_ART)
	var ghost := MapKit.texture_for(block, GHOST_KEY, GHOST_ART)
	return [solid, ghost, ghost, ghost, solid, ghost]


func _split(block: PhaseBlock) -> void:
	if not is_instance_valid(block) or not block.is_inside_tree():
		return
	var parent := block.get_parent()
	for y in block.cells.y:
		for x in block.cells.x:
			var cell := PhaseBlock.new()
			cell.binding_script = block.binding_script
			parent.add_child(cell)
			cell.global_position = block.global_position + (Vector2(x, y) - Vector2(block.cells - Vector2i.ONE) / 2.0) * TILE
	block.queue_free()


func _forget(block: PhaseBlock) -> void:
	_blocks.erase(block)


func reset() -> void:
	_instant = true
