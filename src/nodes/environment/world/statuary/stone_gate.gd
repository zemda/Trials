class_name StoneGate
extends SwitchBarrier
## a stone gate that takes a moment before it falls, stops on the shoulders of whoever stands under it and stays there

const LEAF: Texture2D = preload("res://assets/sprites/world/statuary/gate_leaf.svg")
const HATCH: Texture2D = preload("res://assets/sprites/world/statuary/gate_hatch.svg")

## s before it falls
@export var wait := 0.5
## px per s
@export var fall := 80.0
## another picture than the plain leaf, it hangs on the end that moves
@export var leaf: Texture2D

var _waited := 0.0
var _figures: Array[Node] = []


func _ready() -> void:
	add_to_group(StoneFigure.WALLS)
	step_ticks = maxi(1, roundi(16.0 * Engine.physics_ticks_per_second / fall))
	super()
	_figures = get_tree().get_nodes_in_group(StoneFigure.GROUP)
	_glyph.self_modulate = StonePlate.BONE
	_body.texture = leaf if leaf else LEAF if direction % 2 == 0 else HATCH
	_body.flip_v = direction == Dir.UP
	_body.flip_h = direction == Dir.LEFT
	_apply_length()


func _physics_process(delta: float) -> void:
	_waited = 0.0 if _input.wanted() else _waited + delta
	super(delta)


func reset() -> void:
	_waited = 0.0
	super()


func _paint(want: bool) -> void:
	super(want)
	_glyph.modulate = StonePlate.GLOW if want else Color.WHITE


func wall_rect() -> Rect2:
	return Rect2(global_position, Vector2(_across, length_px()))


func _blocked(next_length: int) -> bool:
	if _waited < wait:
		return true
	var next := _rect(next_length)
	next.position += global_position
	var borne := false
	for figure: StoneFigure in _figures:
		if figure.under(next):
			figure.bear(next.get_center().x)
			borne = true
	return borne or super(next_length)


# the picture hangs on the end that moves
func _apply_length() -> void:
	super()
	_lip.visible = false
	_body.region_rect.position = _body.texture.get_size() - _body.region_rect.size
