class_name SoftNet
extends StageFloor
## dips under whoever is in it

signal took_him

## px of a ring in the wall and what holds on to it
const END := 8.0

## px at its deepest
@export var sag := 7.0
## px a second it gives way and comes back
@export var gives := 60.0

var _depth := 0.0
var _at := 0.0

@onready var _mesh: Sprite2D = $Mesh
@onready var _far: Sprite2D = $Far


func _ready() -> void:
	super()
	var wide := length * TILE
	_mesh.region_rect.size.x = wide - 2.0 * END
	_mesh.set_instance_shader_parameter(&"wide", wide - 2.0 * END)
	_far.position.x = wide
	_give()


func _physics_process(delta: float) -> void:
	var here := standing()
	var depth := move_toward(_depth, sag if not here.is_empty() else 0.0, gives * delta)
	var at := _at
	if not here.is_empty():
		at = clampf(here[0], TILE, length * TILE - TILE)
	if depth == _depth and (is_zero_approx(depth) or at == _at):
		return
	if _depth == 0.0:
		took_him.emit()
	_depth = depth
	_at = at
	_give()


func _give() -> void:
	var at := _at if _depth > 0.0 else length * TILE / 2.0
	_mesh.set_instance_shader_parameter(&"low", Vector2(at - END, _depth))
