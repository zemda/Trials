class_name WarmAir
extends ForceSource
## Lifts whoever has wings spread in it, nobody else.

const TILE := 16.0

## in tiles, from its middle
@export var size := Vector2(6.0, 16.0)
## px/s he rises at
@export var rise := 112.0
## px/s2 it takes to get him there
@export var lift := 900.0

var _rect := Rect2()

@onready var _dust: CPUParticles2D = $Dust
@onready var _glow: Sprite2D = $Glow


func _ready() -> void:
	_rect = Rect2(global_position - size * TILE / 2.0, size * TILE)
	_dust.emission_rect_extents = Vector2(_rect.size.x / 2.0, 1.0)
	_dust.position.y = _rect.size.y / 2.0
	_dust.lifetime = _rect.size.y / rise
	_dust.preprocess = _dust.lifetime
	_glow.scale = _rect.size * Vector2(1.7, 1.15) / _glow.texture.get_size()


func force_at(point: Vector2, _frame: int) -> Vector2:
	if not _rect.has_point(point):
		return Vector2.ZERO
	var player := GameManager.get_player()
	if player.fsm.current_state.state_name != &"GLIDE":
		return Vector2.ZERO
	var short := (player.velocity.y + rise) * Engine.physics_ticks_per_second
	# the wind of a glide counts for more
	return Vector2(0.0, -clampf(short, 0.0, lift) / player.movement_data.glide_wind_scale)
