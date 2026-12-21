class_name LightShaft
extends Fixture

const MAX_RISE := 96.0

@export var max_length := 360.0
## Colours the beam, its pool and the vent it falls through.
@export var tint := Color(0.5, 0.56, 0.85)

@onready var _beam: Sprite2D = $Beam
@onready var _pool: Sprite2D = $Pool
@onready var _dust: CPUParticles2D = $Dust
@onready var _vent: Sprite2D = $Vent


func _ready() -> void:
	for lit: Sprite2D in [_beam, _pool, _vent]:
		lit.self_modulate = tint


## falls through a vent in the ceiling over it onto the first ground in its way
func attach(grid: SolidGrid) -> void:
	var ceiling := grid.ceiling_over(position, MAX_RISE)
	_vent.visible = ceiling < INF
	if _vent.visible:
		position.y = ceiling
	var along := Vector2(-sin(_beam.skew), cos(_beam.skew))
	var length := 1.0
	while length < max_length and not grid.is_solid(grid.cell_at(position + along * length)):
		length += 1.0
	var end := position + along * length
	_beam.scale.y = length / _beam.texture.get_height()
	_pool.position = along * length
	_pool.visible = length < max_length and not grid.is_solid(grid.cell_at(end) + Vector2i.UP)
	_dust.position = along * length * 0.5
	_dust.emission_rect_extents.y = length * 0.4
